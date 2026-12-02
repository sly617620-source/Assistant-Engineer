"""واجهة /api/v1. Starlette + Pydantic. التشغيل: uvicorn app.main:app --app-dir src"""
import json, os, re, secrets, sqlite3, time, uuid, logging, datetime as dt
from collections import defaultdict, deque
import jwt
from pydantic import BaseModel, Field, ConfigDict, ValidationError, model_validator
from starlette.applications import Starlette
from starlette.exceptions import HTTPException
from starlette.middleware import Middleware
from starlette.middleware.cors import CORSMiddleware
from starlette.requests import Request
from starlette.responses import JSONResponse, Response
from starlette.routing import Route, Mount

from . import security as sec
from .calc import CALCULATORS
from .db import DB

log = logging.getLogger("muhandis")
UPLOAD_TYPES = {"image/jpeg": "jpg", "image/png": "png", "image/webp": "webp", "application/pdf": "pdf"}
MAX_UPLOAD = 20 * 1024 * 1024
AI_MONTHLY = {"free": 0, "student": 5, "pro": 30}
DUMMY_HASH = sec.hash_password("dummy-password")

class Err(Exception):
    def __init__(self, status, code, message, details=None):
        self.status, self.code, self.message, self.details = status, code, message, details

def error(status, code, message, details=None, headers=None):
    return JSONResponse({"error": {"code": code, "message": message, "details": details}}, status, headers=headers)

class In(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

class Register(In):
    email: str | None = Field(None, pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$", max_length=254)
    phone: str | None = Field(None, pattern=r"^\+[1-9]\d{7,14}$")
    username: str = Field(pattern=r"^[a-z0-9_]{3,30}$")
    password: str = Field(min_length=10, max_length=128)
    @model_validator(mode="after")
    def one(self):
        if not (self.email or self.phone): raise ValueError("أدخل البريد أو الهاتف")
        return self
class Login(In):
    identifier: str = Field(max_length=254); password: str = Field(max_length=128)
class Refresh(In):
    refresh_token: str = Field(max_length=200)
class Project(In):
    title: str = Field(min_length=2, max_length=120); description: str = Field("", max_length=4000)
class Presign(In):
    filename: str = Field(max_length=200); content_type: str; bytes: int = Field(gt=0, le=MAX_UPLOAD)
class Publish(In):
    visibility: str = Field(pattern="^(private|public)$")
class AIReq(In):
    kind: str = Field(pattern="^(sketch|lighting_materials|plan_review)$")
    description: str = Field(min_length=10, max_length=4000)
    external_processing_consent: bool
class Post(In):
    body: str = Field(min_length=2, max_length=2000)
class Report(In):
    target_type: str = Field(pattern="^(post|comment|block|user)$"); target_id: str = Field(max_length=64)
    reason: str = Field(min_length=3, max_length=500)
class Checkout(In):
    plan: str = Field(pattern="^(student|pro)$")

async def body(request: Request, model):
    raw = await request.body()
    if len(raw) > 64_000: raise Err(413, "too_large", "حجم الطلب كبير")
    try:
        return model.model_validate_json(raw or b"{}")
    except ValidationError as e:
        raise Err(422, "validation_error", "تحقق من المدخلات",
                  [{"field": ".".join(map(str, x["loc"])), "message": x["msg"]} for x in e.errors()])

def user(request: Request) -> dict:
    h = request.headers.get("authorization", "")
    try:
        uid = sec.read_token(h.removeprefix("Bearer "), request.app.state.cfg["JWT_SECRET"])
    except jwt.PyJWTError:
        raise Err(401, "unauthorized", "سجّل الدخول للمتابعة")
    rows = request.app.state.db.q("SELECT * FROM users WHERE id=?", uid)
    if not rows: raise Err(401, "unauthorized", "الحساب غير موجود")
    return rows[0]

def db(r: Request) -> DB: return r.app.state.db
def audit(r, actor, action, target=""): db(r).q("INSERT INTO audit_logs(actor,action,target) VALUES(?,?,?)", actor, action, target)

def page_args(r: Request):
    try:
        page, size = int(r.query_params.get("page", 1)), int(r.query_params.get("page_size", 20))
    except ValueError:
        raise Err(422, "validation_error", "رقم الصفحة غير صالح")
    if not (1 <= page <= 10_000 and 1 <= size <= 100): raise Err(422, "validation_error", "حدود الترقيم غير صالحة")
    return page, size

def paged(items, page, size):
    return JSONResponse({"items": items[(page - 1) * size: page * size], "page": page, "page_size": size, "total": len(items)})

def tokens(r, uid):
    refresh = secrets.token_urlsafe(48)
    db(r).q("INSERT INTO refresh_tokens VALUES(?,?,?)", sec.sha256(refresh), uid, int(time.time()) + 30 * 86400)
    return {"access_token": sec.access_token(uid, r.app.state.cfg["JWT_SECRET"]), "refresh_token": refresh, "token_type": "bearer"}

# ---------- المصادقة ----------
async def register(r):
    d = await body(r, Register); uid = str(uuid.uuid4())
    try:
        db(r).q("INSERT INTO users(id,email,phone,username,password_hash) VALUES(?,?,?,?,?)",
                uid, d.email.lower() if d.email else None, d.phone, d.username, sec.hash_password(d.password))
    except sqlite3.IntegrityError:
        raise Err(409, "conflict", "تعذر إنشاء الحساب بهذه البيانات")
    audit(r, uid, "register")
    return JSONResponse(tokens(r, uid), 201)

async def login(r):
    d = await body(r, Login)
    rows = db(r).q("SELECT * FROM users WHERE email=? OR phone=?", d.identifier.lower(), d.identifier)
    ok = sec.verify_password(d.password, rows[0]["password_hash"] if rows else DUMMY_HASH)
    if not rows or not ok: raise Err(401, "invalid_credentials", "بيانات الدخول غير صحيحة")
    audit(r, rows[0]["id"], "login")
    return JSONResponse(tokens(r, rows[0]["id"]))

async def refresh(r):
    d = await body(r, Refresh)
    # حذف وإرجاع في عملية واحدة: الرمز يستخدم مرة واحدة
    rows = db(r).q("DELETE FROM refresh_tokens WHERE hash=? RETURNING user_id, expires", sec.sha256(d.refresh_token))
    if not rows or rows[0]["expires"] < time.time(): raise Err(401, "unauthorized", "انتهت الجلسة")
    return JSONResponse(tokens(r, rows[0]["user_id"]))

async def logout(r):
    d = await body(r, Refresh)
    db(r).q("DELETE FROM refresh_tokens WHERE hash=?", sec.sha256(d.refresh_token))
    return Response(status_code=204)

# ---------- المكتبة ----------
def block_view(row): return json.loads(row["meta"])

async def blocks(r):
    page, size = page_args(r)
    term, cat = r.query_params.get("q", "").strip().lower()[:80], r.query_params.get("category", "")
    items = [block_view(b) for b in db(r).q("SELECT * FROM blocks ORDER BY id")
             if (not cat or b["category"] == cat)
             and (not term or term in f'{b["name_ar"]} {b["name_en"]} {b["tags"]}'.lower())]
    return paged(items, page, size)

def find_block(r):
    rows = db(r).q("SELECT * FROM blocks WHERE id=?", r.path_params["id"])
    if not rows: raise Err(404, "not_found", "البلوك غير موجود")
    return rows[0]

async def block(r): return JSONResponse(block_view(find_block(r)))

def signed(r, method, key, headers=None):
    c = r.app.state.cfg
    if not (c.get("S3_ACCESS_KEY") and c.get("S3_SECRET_KEY") and c.get("S3_HOST")):
        raise Err(503, "storage_unavailable", "خدمة التخزين غير مهيأة")
    return sec.presign(method, c["S3_HOST"], key, c["S3_ACCESS_KEY"], c["S3_SECRET_KEY"], c.get("S3_REGION", "me-south-1"), headers=headers)

async def download(r):
    u, b = user(r), find_block(r)
    if not b["is_free"] and u["plan"] == "free": raise Err(402, "upgrade_required", "هذا البلوك ضمن الخطط المدفوعة")
    url = signed(r, "GET", f"blocks/source/{b['id']}.dwg")
    audit(r, u["id"], "block.download", b["id"])
    return JSONResponse({"url": url, "expires_in": 600})

async def templates(r):
    items = [{"id": f"tpl-{p.lower()}-{s}", "paper": p, "scale": f"1:{s}", "status": "planned"} for p, s in (("A1", 100), ("A3", 50))]
    return paged(items, *page_args(r))

async def calculators(r):
    return JSONResponse({"items": [{"id": k, "name_ar": n, "input_schema": m.model_json_schema()} for k, (n, m, _) in CALCULATORS.items()]})

async def compute(r):
    c = CALCULATORS.get(r.path_params["id"])
    if not c: raise Err(404, "not_found", "الحاسبة غير موجودة")
    return JSONResponse(c[2](await body(r, c[1])))

# ---------- المشاريع والبورتفوليو ----------
async def create_project(r):
    u, d = user(r), await body(r, Project); pid = str(uuid.uuid4())
    # شرط الحد داخل أمر الإدراج نفسه لمنع تجاوزه بطلبات متزامنة
    row = db(r).q("""INSERT INTO projects(id,owner_id,title,description) SELECT ?,?,?,?
                     WHERE ?<>'free' OR (SELECT count(*) FROM projects WHERE owner_id=?)<3 RETURNING id""",
                  pid, u["id"], d.title, d.description, u["plan"], u["id"])
    if not row: raise Err(402, "limit_reached", "الخطة المجانية تسمح بثلاثة مشاريع")
    return JSONResponse({"id": pid, "title": d.title, "visibility": "private"}, 201)

def owned(r, u):
    rows = db(r).q("SELECT * FROM projects WHERE id=? AND owner_id=?", r.path_params["id"], u["id"])
    if not rows: raise Err(404, "not_found", "المشروع غير موجود")
    return rows[0]

async def presign_asset(r):
    u = user(r); p = owned(r, u); d = await body(r, Presign)
    ext = UPLOAD_TYPES.get(d.content_type)
    if not ext: raise Err(415, "unsupported_type", "نوع الملف غير مدعوم")
    key = f"uploads/{u['id']}/{p['id']}/{uuid.uuid4()}.{ext}"   # لا نستخدم اسم الملف القادم من العميل
    headers = {"content-type": d.content_type, "content-length": str(d.bytes)}
    url = signed(r, "PUT", key, headers)
    db(r).q("INSERT INTO assets VALUES(?,?,?,?,?)", str(uuid.uuid4()), p["id"], key, d.content_type, d.bytes)
    return JSONResponse({"url": url, "method": "PUT", "headers": headers, "key": key, "expires_in": 600})

async def publish(r):
    u = user(r); p = owned(r, u); d = await body(r, Publish)
    db(r).q("UPDATE projects SET visibility=? WHERE id=?", d.visibility, p["id"])
    audit(r, u["id"], f"project.{d.visibility}", p["id"])
    return JSONResponse({"id": p["id"], "visibility": d.visibility})

async def portfolio(r):
    rows = db(r).q("""SELECT p.id,p.title,p.description FROM projects p JOIN users u ON u.id=p.owner_id
                      WHERE u.username=? AND p.visibility='public' ORDER BY p.title""", r.path_params["username"])
    if not rows: raise Err(404, "not_found", "لا يوجد بورتفوليو منشور")
    return JSONResponse({"username": r.path_params["username"], "projects": rows})

# ---------- الذكاء الاصطناعي ----------
def month(): return dt.date.today().strftime("%Y-%m")

async def ai_create(r):
    u, d = user(r), await body(r, AIReq)
    if not d.external_processing_consent: raise Err(403, "consent_required", "يلزم موافقتك قبل المعالجة لدى مزود خارجي")
    rid = str(uuid.uuid4()); limit = AI_MONTHLY[u["plan"]]
    row = db(r).q("""INSERT INTO ai_requests SELECT ?,?,?,'queued',?
                     WHERE (SELECT count(*) FROM ai_requests WHERE user_id=? AND month=?)<? RETURNING id""",
                  rid, u["id"], d.kind, month(), u["id"], month(), limit)
    if not row: raise Err(402, "quota_exceeded", "استنفدت حد عمليات الذكاء الاصطناعي")
    audit(r, u["id"], "ai.consent", rid)
    return JSONResponse({"id": rid, "status": "queued", "notice": "لم يُربط مزود ذكاء اصطناعي بعد"}, 202)

async def ai_get(r):
    u = user(r)
    rows = db(r).q("SELECT id,kind,status FROM ai_requests WHERE id=? AND user_id=?", r.path_params["id"], u["id"])
    if not rows: raise Err(404, "not_found", "الطلب غير موجود")
    return JSONResponse({**rows[0], "result": None, "confidence": None,
                         "disclaimer": "الذكاء الاصطناعي مساعد وليس اعتمادًا هندسيًا أو نظاميًا"})

async def usage(r):
    u = user(r)
    used = db(r).q("SELECT count(*) c FROM ai_requests WHERE user_id=? AND month=?", u["id"], month())[0]["c"]
    n = db(r).q("SELECT count(*) c FROM projects WHERE owner_id=?", u["id"])[0]["c"]
    return JSONResponse({"plan": u["plan"], "ai": {"used": used, "limit": AI_MONTHLY[u["plan"]]},
                         "projects": {"used": n, "limit": 3 if u["plan"] == "free" else None}})

# ---------- المجتمع والإبلاغ والدفع ----------
async def create_post(r):
    u, d = user(r), await body(r, Post); pid = str(uuid.uuid4())
    db(r).q("INSERT INTO posts VALUES(?,?,?,'pending')", pid, u["id"], d.body)
    return JSONResponse({"id": pid, "status": "pending"}, 201)

async def create_report(r):
    u, d = user(r), await body(r, Report); rid = str(uuid.uuid4())
    try:
        db(r).q("INSERT INTO reports VALUES(?,?,?,?,?)", rid, u["id"], d.target_type, d.target_id, d.reason)
    except sqlite3.IntegrityError:
        raise Err(409, "conflict", "سبق أن أبلغت عن هذا المحتوى")
    return JSONResponse({"id": rid}, 201)

async def checkout(r):
    user(r); await body(r, Checkout)
    raise Err(501, "not_implemented", "الدفع غير مفعل: يلزم ربط مزود دفع مرخص")

async def webhook(r):
    raw = await r.body()
    if not sec.verify_webhook(raw, r.headers.get("x-timestamp", ""), r.headers.get("x-signature", ""),
                              r.app.state.cfg.get("PAYMENT_WEBHOOK_SECRET", "")):
        raise Err(401, "bad_signature", "توقيع غير صالح")
    try:
        event_id = str(json.loads(raw)["id"])
    except (ValueError, KeyError, TypeError):
        raise Err(422, "validation_error", "حدث غير صالح")
    new = db(r).q("INSERT OR IGNORE INTO payment_events VALUES(?,?) RETURNING id", event_id, raw.decode())
    return JSONResponse({"received": True, "duplicate": not new})   # لا يغيّر الخطة قبل ربط المزود الفعلي

async def health(r): return JSONResponse({"ok": True})

class RateLimit:
    """حد بسيط في الذاكرة لكل عنوان. في الإنتاج استخدم Redis."""
    def __init__(self, app, general=120, auth=10, window=60):
        self.app, self.general, self.auth, self.window = app, general, auth, window
        self.hits = defaultdict(deque)
    async def __call__(self, scope, receive, send):
        if scope["type"] != "http": return await self.app(scope, receive, send)
        is_auth = bool(re.search(r"/auth/(login|register)$", scope["path"]))
        key = ((scope.get("client") or ["?"])[0], is_auth)
        now, q = time.monotonic(), self.hits[key]
        while q and now - q[0] > self.window: q.popleft()
        if len(q) >= (self.auth if is_auth else self.general):
            return await error(429, "rate_limited", "طلبات كثيرة، حاول لاحقًا", headers={"Retry-After": str(self.window)})(scope, receive, send)
        q.append(now)
        await self.app(scope, receive, send)

ROUTES = [
    ("POST", "/auth/register", register), ("POST", "/auth/login", login), ("POST", "/auth/refresh", refresh),
    ("POST", "/auth/logout", logout), ("GET", "/blocks", blocks), ("GET", "/blocks/{id}", block),
    ("POST", "/blocks/{id}/download", download), ("GET", "/templates", templates), ("GET", "/calculators", calculators),
    ("POST", "/calculators/{id}", compute), ("POST", "/projects", create_project),
    ("POST", "/projects/{id}/assets/presign", presign_asset), ("POST", "/projects/{id}/publish", publish),
    ("GET", "/portfolios/{username}", portfolio), ("POST", "/ai/requests", ai_create), ("GET", "/ai/requests/{id}", ai_get),
    ("POST", "/community/posts", create_post), ("POST", "/reports", create_report), ("GET", "/me/usage", usage),
    ("POST", "/subscriptions/checkout", checkout), ("POST", "/webhooks/payments", webhook),
]

def create_app(cfg: dict | None = None, **limits) -> Starlette:
    cfg = dict(cfg if cfg is not None else os.environ)
    if len(cfg.get("JWT_SECRET", "")) < 32:
        raise RuntimeError("JWT_SECRET مطلوب (32 حرفًا على الأقل)")
    async def on_err(_, e: Err): return error(e.status, e.code, e.message, e.details)
    async def on_http(_, e: HTTPException): return error(e.status_code, "http_error", e.detail)
    async def on_crash(_, e: Exception):
        log.exception("unhandled"); return error(500, "internal_error", "حدث خطأ غير متوقع")
    mw = [Middleware(CORSMiddleware, allow_origins=[o for o in cfg.get("CORS_ORIGINS", "").split(",") if o],
                     allow_methods=["GET", "POST"], allow_headers=["authorization", "content-type"]),
          Middleware(RateLimit, **limits)]
    app = Starlette(middleware=mw, exception_handlers={Err: on_err, HTTPException: on_http, Exception: on_crash},
                    routes=[Route("/health", health), Mount("/api/v1", routes=[Route(p, f, methods=[m]) for m, p, f in ROUTES])])
    app.state.cfg, app.state.db = cfg, DB(cfg.get("DB_PATH", "dev.sqlite3"))
    return app

def __getattr__(name):   # uvicorn app.main:app  (يُنشأ عند الطلب فقط)
    if name == "app":
        globals()["app"] = create_app(); return globals()["app"]
    raise AttributeError(name)
