"""كلمات المرور (scrypt)، الرموز (JWT)، روابط S3 الموقعة (SigV4)، وتوقيع Webhook."""
import hashlib, hmac, secrets, time, datetime as dt
from urllib.parse import quote
import jwt

def hash_password(p: str) -> str:
    salt = secrets.token_bytes(16)
    d = hashlib.scrypt(p.encode(), salt=salt, n=2**14, r=8, p=5, maxmem=64 * 1024 * 1024)
    return f"{salt.hex()}${d.hex()}"

def verify_password(p: str, stored: str) -> bool:
    salt, d = stored.split("$")
    got = hashlib.scrypt(p.encode(), salt=bytes.fromhex(salt), n=2**14, r=8, p=5, maxmem=64 * 1024 * 1024)
    return hmac.compare_digest(got.hex(), d)

def access_token(user_id: str, secret: str, ttl: int = 900) -> str:
    return jwt.encode({"sub": user_id, "exp": int(time.time()) + ttl, "typ": "access"}, secret, algorithm="HS256")

def read_token(token: str, secret: str) -> str:
    c = jwt.decode(token, secret, algorithms=["HS256"], options={"require": ["exp", "sub"]})
    if c.get("typ") != "access":
        raise jwt.InvalidTokenError("wrong type")
    return c["sub"]

def sha256(s: str) -> str: return hashlib.sha256(s.encode()).hexdigest()

def presign(method: str, host: str, key: str, access_key: str, secret_key: str, region: str,
            expires: int = 600, headers: dict | None = None, now: dt.datetime | None = None) -> str:
    """رابط موقّع بصيغة AWS Signature V4 (query string). الترويسات الموقعة يجب أن يرسلها العميل كما هي."""
    now = now or dt.datetime.now(dt.timezone.utc)
    amz, day = now.strftime("%Y%m%dT%H%M%SZ"), now.strftime("%Y%m%d")
    scope = f"{day}/{region}/s3/aws4_request"
    h = {"host": host, **{k.lower(): str(v) for k, v in (headers or {}).items()}}
    signed = ";".join(sorted(h))
    params = {"X-Amz-Algorithm": "AWS4-HMAC-SHA256", "X-Amz-Credential": f"{access_key}/{scope}",
              "X-Amz-Date": amz, "X-Amz-Expires": str(expires), "X-Amz-SignedHeaders": signed}
    qs = "&".join(f"{quote(k, safe='-_.~')}={quote(v, safe='-_.~')}" for k, v in sorted(params.items()))
    path = "/" + quote(key, safe="/-_.~")
    canon = "\n".join([method, path, qs, "".join(f"{k}:{h[k]}\n" for k in sorted(h)), signed, "UNSIGNED-PAYLOAD"])
    to_sign = "\n".join(["AWS4-HMAC-SHA256", amz, scope, sha256(canon)])
    k = ("AWS4" + secret_key).encode()
    for part in (day, region, "s3", "aws4_request"):
        k = hmac.new(k, part.encode(), hashlib.sha256).digest()
    sig = hmac.new(k, to_sign.encode(), hashlib.sha256).hexdigest()
    return f"https://{host}{path}?{qs}&X-Amz-Signature={sig}"

def verify_webhook(body: bytes, timestamp: str, signature: str, secret: str, tolerance: int = 300) -> bool:
    """مخطط توقيع عام (HMAC-SHA256). يجب استبداله بمخطط مزود الدفع الفعلي عند التكامل."""
    if not secret or not timestamp.isdigit() or abs(time.time() - int(timestamp)) > tolerance:
        return False
    good = hmac.new(secret.encode(), timestamp.encode() + b"." + body, hashlib.sha256).hexdigest()
    return hmac.compare_digest(good.encode(), signature.encode())
