# مساعد المهندس (Muhandis Assistant) — حزمة بداية 0.1.0
**ليست جاهزة للإنتاج.**

| الجزء | ما تحقق |
|---|---|
| Backend | 11 اختبارًا آليًا ناجحًا (SQLite) |
| ترحيل PostgreSQL | طُبّق على PostgreSQL 16 |
| معاينة الويب | اختُبرت في Chromium |
| الهوية | وُلّدت وفُحصت عينة منها بصريًا |
| Flutter | **لم يُترجم ولم يُختبر** |
| AutoLISP | **فحص أقواس فقط** |
| الذكاء الاصطناعي، الدفع، الإدارة، DWG/DWT | **غير منفذة** |

## التشغيل (Python 3.11+)
```bash
cd backend
python -m venv .venv && source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python -m pytest tests
export JWT_SECRET=$(python -c "import secrets;print(secrets.token_hex(32))")
export CORS_ORIGINS=http://localhost:8080
uvicorn app.main:app --app-dir src --port 8000
```
PowerShell: `$env:JWT_SECRET = python -c "import secrets;print(secrets.token_hex(32))"` و`$env:CORS_ORIGINS="http://localhost:8080"`.
`.env.example` مرجع للمتغيرات؛ الكود لا يقرأ ملف `.env` تلقائيًا.

في طرفية ثانية: `cd apps/web && python -m http.server 8080` ثم افتح http://localhost:8080

## الوثائق (بترتيب البنود الـ21)
| الملف | البنود |
|---|---|
| docs/01-product.md | 1–6 |
| docs/02-architecture-db.md | 7–8 |
| شجرة المشروع أدناه | 9 |
| docs/03-screens-api.md | 10–11 |
| docs/04-code-branding.md | 12–13 |
| docs/05-security-business.md | 14–15 |
| docs/06-testing-plan.md | 16 |
| docs/07-roadmap-growth-cost.md | 17–21 |

## 9. شجرة المشروع
```
muhandis-assistant/
├── apps/{mobile_flutter,web}
├── backend/{src,tests,migrations}
├── packages/{design_system,shared_models,api_client}
├── assets/{branding,fonts,icons,illustrations}
├── blocks/{source,previews,metadata,licenses}
├── templates/{dwt,dwg,documentation}
├── lisp/{mvassist.lsp,tests,README.md}
├── docs/  infra/  .env.example  README.md
```
