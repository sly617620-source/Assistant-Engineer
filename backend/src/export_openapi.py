"""يولّد docs/openapi.json من المسارات والنماذج الفعلية."""
import json, re
from pathlib import Path
from app import main as m
from app.calc import CALCULATORS
MODELS = {"register": m.Register, "login": m.Login, "refresh": m.Refresh, "logout": m.Refresh, "create_project": m.Project,
          "presign_asset": m.Presign, "publish": m.Publish, "ai_create": m.AIReq, "create_post": m.Post,
          "create_report": m.Report, "checkout": m.Checkout}
PUBLIC = {"register", "login", "refresh", "logout", "blocks", "block", "templates", "calculators", "compute", "portfolio", "webhook"}
STATUS = {"register": "201", "logout": "204", "create_project": "201", "ai_create": "202", "create_post": "201", "create_report": "201", "checkout": "501"}
schemas = {"Error": {"type": "object", "properties": {"error": {"type": "object", "properties": {
    "code": {"type": "string"}, "message": {"type": "string"}, "details": {}}}}}}
paths = {}
for method, path, fn in m.ROUTES:
    n = fn.__name__
    op = {"operationId": f"{n}", "responses": {STATUS.get(n, "200"): {"description": "الاستجابة"},
          "default": {"description": "خطأ موحد", "content": {"application/json": {"schema": {"$ref": "#/components/schemas/Error"}}}}}}
    params = [{"name": p, "in": "path", "required": True, "schema": {"type": "string"}} for p in re.findall(r"{(\w+)}", path)]
    if n in ("blocks", "templates"):
        params += [{"name": p, "in": "query", "schema": {"type": "integer"}} for p in ("page", "page_size")]
    if n == "blocks":
        params += [{"name": p, "in": "query", "schema": {"type": "string"}} for p in ("q", "category")]
    if n == "webhook":
        params += [{"name": p, "in": "header", "required": True, "schema": {"type": "string"}} for p in ("x-timestamp", "x-signature")]
    if params: op["parameters"] = params
    model = MODELS.get(n)
    if model:
        schemas[model.__name__] = model.model_json_schema()
        op["requestBody"] = {"required": True, "content": {"application/json": {"schema": {"$ref": f"#/components/schemas/{model.__name__}"}}}}
    if n == "compute":
        for _, c, _f in CALCULATORS.values(): schemas[c.__name__] = c.model_json_schema()
        op["requestBody"] = {"required": True, "content": {"application/json": {"schema": {"anyOf": [{"$ref": f"#/components/schemas/{c.__name__}"} for _, c, _f in CALCULATORS.values()]}}}}
    if n not in PUBLIC: op["security"] = [{"bearer": []}]
    paths.setdefault("/api/v1" + path, {})[method.lower()] = op
spec = {"openapi": "3.1.0", "info": {"title": "Muhandis Assistant API", "version": "0.1.0"}, "paths": paths,
        "components": {"schemas": schemas, "securitySchemes": {"bearer": {"type": "http", "scheme": "bearer", "bearerFormat": "JWT"}}}}
out = Path(__file__).resolve().parents[2] / "docs" / "openapi.json"
out.write_text(json.dumps(spec, ensure_ascii=False, indent=2), encoding="utf-8")
print(len(paths), "paths")
