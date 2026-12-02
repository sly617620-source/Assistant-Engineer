import datetime as dt, hashlib, hmac, json, sys, time
from pathlib import Path
import pytest
from starlette.testclient import TestClient
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
from app import security as sec
from app.main import create_app

CFG = {"JWT_SECRET": "t" * 40, "DB_PATH": ":memory:", "S3_HOST": "bucket.example.com",
       "S3_ACCESS_KEY": "test-access", "S3_SECRET_KEY": "test-secret", "PAYMENT_WEBHOOK_SECRET": "whsec-test"}
V = "/api/v1"

@pytest.fixture
def c():
    return TestClient(create_app(CFG, general=1000, auth=1000))

def signup(c, name="sara"):
    r = c.post(f"{V}/auth/register", json={"email": f"{name}@example.com", "username": name, "password": "long-password-1"})
    assert r.status_code == 201, r.text
    return {"Authorization": f"Bearer {r.json()['access_token']}"}, r.json()

def test_auth_flow_and_refresh_rotation(c):
    _, t = signup(c)
    assert c.post(f"{V}/auth/login", json={"identifier": "sara@example.com", "password": "long-password-1"}).status_code == 200
    assert c.post(f"{V}/auth/login", json={"identifier": "sara@example.com", "password": "wrong-password"}).status_code == 401
    rt = {"refresh_token": t["refresh_token"]}
    new = c.post(f"{V}/auth/refresh", json=rt)
    assert new.status_code == 200
    assert c.post(f"{V}/auth/refresh", json=rt).status_code == 401
    nrt = {"refresh_token": new.json()["refresh_token"]}
    assert c.post(f"{V}/auth/logout", json=nrt).status_code == 204
    assert c.post(f"{V}/auth/refresh", json=nrt).status_code == 401

def test_phone_register_and_validation(c):
    ok = c.post(f"{V}/auth/register", json={"phone": "+966500000000", "username": "omar", "password": "long-password-1"})
    assert ok.status_code == 201
    bad = c.post(f"{V}/auth/register", json={"username": "x", "password": "1", "role": "admin"})
    assert bad.status_code == 422 and bad.json()["error"]["code"] == "validation_error"

def test_blocks_search_arabic_pagination(c):
    r = c.get(f"{V}/blocks", params={"q": "باب"}).json()
    assert r["total"] == 1 and r["items"][0]["id"] == "blk-door-090"
    assert len(c.get(f"{V}/blocks?page_size=3&page=2").json()["items"]) == 3
    assert c.get(f"{V}/blocks?page_size=1000").status_code == 422
    assert c.get(f"{V}/blocks/nope").json()["error"]["code"] == "not_found"

def test_download_permissions(c):
    assert c.post(f"{V}/blocks/blk-door-090/download").status_code == 401
    h, _ = signup(c)
    assert "X-Amz-Signature=" in c.post(f"{V}/blocks/blk-door-090/download", headers=h).json()["url"]
    assert c.post(f"{V}/blocks/blk-sofa-3/download", headers=h).status_code == 402

def test_projects_limit_upload_isolation_and_portfolio(c):
    h, _ = signup(c); other, _ = signup(c, "noor")
    ids = [c.post(f"{V}/projects", headers=h, json={"title": f"مشروع {i}"}).json()["id"] for i in range(3)]
    assert c.post(f"{V}/projects", headers=h, json={"title": "رابع"}).status_code == 402
    u = f"{V}/projects/{ids[0]}/assets/presign"
    f = {"filename": "../../x.pdf", "content_type": "application/pdf", "bytes": 1000}
    r = c.post(u, headers=h, json=f)
    assert r.status_code == 200 and ".." not in r.json()["key"] and "content-length" in r.json()["url"]
    assert c.post(u, headers=other, json=f).status_code == 404
    assert c.post(u, headers=h, json={**f, "content_type": "text/html"}).status_code == 415
    assert c.post(u, headers=h, json={**f, "bytes": 10**9}).status_code == 422
    assert c.get(f"{V}/portfolios/sara").status_code == 404           # خاص افتراضيًا
    c.post(f"{V}/projects/{ids[0]}/publish", headers=h, json={"visibility": "public"})
    assert len(c.get(f"{V}/portfolios/sara").json()["projects"]) == 1
    c.post(f"{V}/projects/{ids[0]}/publish", headers=h, json={"visibility": "private"})  # إلغاء المشاركة
    assert c.get(f"{V}/portfolios/sara").status_code == 404

def test_ai_consent_quota_and_privacy(c):
    h, _ = signup(c); other, _ = signup(c, "noor")
    q = {"kind": "lighting_materials", "description": "غرفة معيشة بنافذة جنوبية", "external_processing_consent": False}
    assert c.post(f"{V}/ai/requests", headers=h, json=q).status_code == 403
    q["external_processing_consent"] = True
    assert c.post(f"{V}/ai/requests", headers=h, json=q).status_code == 402   # المجانية: صفر
    c.app.state.db.q("UPDATE users SET plan='student' WHERE username='sara'")
    codes = [c.post(f"{V}/ai/requests", headers=h, json=q) for _ in range(6)]
    assert [x.status_code for x in codes] == [202] * 5 + [402]
    rid = codes[0].json()["id"]
    assert c.get(f"{V}/ai/requests/{rid}", headers=h).status_code == 200
    assert c.get(f"{V}/ai/requests/{rid}", headers=other).status_code == 404
    assert c.get(f"{V}/me/usage", headers=h).json()["ai"] == {"used": 5, "limit": 5}

def test_community_reports_checkout_templates(c):
    h, _ = signup(c)
    assert c.post(f"{V}/community/posts", headers=h, json={"body": "عملي الأول"}).json()["status"] == "pending"
    rep = {"target_type": "post", "target_id": "1", "reason": "محتوى مخالف"}
    assert c.post(f"{V}/reports", headers=h, json=rep).status_code == 201
    assert c.post(f"{V}/reports", headers=h, json=rep).status_code == 409
    assert c.post(f"{V}/subscriptions/checkout", headers=h, json={"plan": "pro"}).status_code == 501
    assert c.get(f"{V}/templates").json()["total"] == 2

def test_calculators(c):
    def run(k, body): return c.post(f"{V}/calculators/{k}", json=body)
    assert len(c.get(f"{V}/calculators").json()["items"]) == 5
    assert run("area", {"length_m": 4, "width_m": 3.75}).json()["area_m2"] == 15
    assert run("slope", {"rise_m": 1, "run_m": 12}).json()["percent"] == 8.33
    assert run("units", {"value": 1, "from_unit": "ft", "to_unit": "mm"}).json()["value"] == 304.8
    assert run("finishes", {"area_m2": 100, "coverage_m2_per_unit": 10, "coats": 2}).json()["units_to_buy"] == 22
    assert "ليس بديلًا" in run("load", {"area_m2": 10, "dead_kn_m2": 4, "live_kn_m2": 2}).json()["warning"]
    assert run("slope", {"rise_m": 1, "run_m": 0}).status_code == 422

def test_webhook_signature_and_idempotency(c):
    body = json.dumps({"id": "evt_1"}).encode(); ts = str(int(time.time()))
    sig = hmac.new(b"whsec-test", ts.encode() + b"." + body, hashlib.sha256).hexdigest()
    h = {"x-timestamp": ts, "x-signature": sig}
    assert c.post(f"{V}/webhooks/payments", content=body, headers=h).json()["duplicate"] is False
    assert c.post(f"{V}/webhooks/payments", content=body, headers=h).json()["duplicate"] is True
    assert c.post(f"{V}/webhooks/payments", content=body + b" ", headers=h).status_code == 401

def test_rate_limit_and_secret_required():
    c = TestClient(create_app(CFG, auth=2))
    codes = [c.post(f"{V}/auth/login", json={"identifier": "a", "password": "b"}).status_code for _ in range(3)]
    assert codes == [401, 401, 429]
    with pytest.raises(RuntimeError):
        create_app({"JWT_SECRET": "short"})

def test_presign_matches_aws_published_example():
    """مثال AWS المنشور في توثيق SigV4 (مفاتيح توضيحية عامة وليست حقيقية)."""
    url = sec.presign("GET", "examplebucket.s3.amazonaws.com", "test.txt", "AKIAIOSFODNN7" + "EXAMPLE",
                      "wJalrXUtnFEMI/K7MDENG/bPxRfiCY" + "EXAMPLEKEY", "us-east-1", 86400,
                      now=dt.datetime(2013, 5, 24, tzinfo=dt.timezone.utc))
    assert url.endswith("aeeed9bbccd4d02ee5c0109b86d86835f995330da4c265957d157751f604d404")
