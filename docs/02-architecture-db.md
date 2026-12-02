# المعمارية وقاعدة البيانات

## 7. المعمارية التقنية
```mermaid
flowchart LR
  A[Flutter: Android / iOS / Web] -->|HTTPS REST| B[API /api/v1]
  B --> P[(PostgreSQL)]
  B -->|Signed URL| S[(S3)]
  A -->|رفع وتنزيل مباشر| S
  B --> Q[طابور مهام] --> W[عامل: فحص ملفات / AI]
  W --> X[مزود AI خارجي بعد الموافقة]
  Pay[مزود دفع مرخص] -->|Webhook موقع| B
  B --> M[سجلات ومراقبة]
```
| القرار | الاختيار | السبب |
|---|---|---|
| العميل | Flutter + Riverpod | قاعدة كود واحدة؛ `AsyncValue` للتحميل والخطأ |
| الخادم | Python: Starlette + Pydantic | **انحراف عن الطلب:** FastAPI لم يكن متاحًا في بيئة البناء. FastAPI مبني على Starlette، والانتقال إليه محدود، ويُنصح به قبل التوسع |
| البيانات | PostgreSQL | علاقات ومدفوعات وتدقيق؛ أنسب من Firestore هنا |
| التطوير المحلي | SQLite | **الكود الحالي يعمل على SQLite**؛ ربط PostgreSQL مهمة لم تُنفذ |
| التخزين | S3 + SigV4 | روابط مؤقتة؛ المفاتيح في الخادم فقط |
| البحث | PostgreSQL (pg_trgm + تطبيع عربي) | يكفي للبداية |
| الإشعارات | FCM/APNs وبريد | لم تُنفذ |
| المراقبة | Sentry + سجلات ومقاييس | لم تُنفذ |
| الويب | Flutter Web | صفحة البورتفوليو العامة تحتاج HTML من الخادم لظهور Open Graph |

مفاتيح OpenAI أو Stability AI لا توضع في Flutter إطلاقًا.

## 8. مخطط قاعدة البيانات
الأنواع والمفاتيح والفهارس الفعلية في `backend/migrations/001_init.sql` (طُبّق بنجاح على PostgreSQL 16: ‏25 جدولًا).

```mermaid
erDiagram
  users ||--|| profiles : has
  users ||--o{ user_roles : has
  roles ||--o{ user_roles : in
  users ||--o{ projects : owns
  projects ||--o{ project_assets : has
  users ||--o| portfolios : has
  portfolios ||--o{ portfolio_items : has
  projects ||--o{ portfolio_items : in
  blocks ||--o{ block_files : has
  blocks ||--o{ block_variants : has
  templates ||--o{ template_versions : has
  users ||--o{ ai_requests : makes
  ai_requests ||--o| ai_results : yields
  users ||--o{ community_posts : writes
  community_posts ||--o{ comments : has
  users ||--o{ subscriptions : holds
  subscriptions ||--o{ payments : has
```

التشفير: القرص والنسخ مشفرة كلها. «تشفير حقلي» أدناه يعني تشفيرًا إضافيًا في التطبيق بمفتاح KMS (**غير منفذ بعد**). كلمات المرور والرموز تُجزّأ ولا تُشفّر.

| الجدول | المفتاح | العلاقات | الحساس | تشفير حقلي | سياسة الحذف |
|---|---|---|---|---|---|
| users | id | — | بريد، هاتف، تجزئة | الهاتف (مع فهرس أعمى) | تعطيل ثم إخفاء الهوية خلال 30 يومًا |
| profiles | user_id | users | الاسم، الدولة | — | مع المستخدم |
| roles | id | — | — | — | ثابت |
| user_roles | user+role | users, roles | الصلاحيات | — | مع المستخدم |
| blocks | id | — | — | — | retired لا حذف |
| block_files | id | blocks | مفتاح التخزين | — | مع البلوك |
| block_variants | block+view | blocks | — | — | مع البلوك |
| templates | id | — | — | — | retired |
| template_versions | id | templates | — | — | تُحفظ |
| lessons | id | — | — | — | أرشفة |
| projects | id | users | محتوى خاص | — | حذف ناعم 30 يومًا |
| project_assets | id | projects | الملفات | تشفير S3 | حذف الكائن والسجل |
| portfolios | id | users | رمز المشاركة (مجزأ) | — | مع المستخدم |
| portfolio_items | portfolio+project | كلاهما | — | — | تتابعي |
| ai_requests | id | users | المدخلات والموافقة | المدخلات | 90 يومًا أو بطلب |
| ai_results | id | ai_requests | النتيجة | النتيجة | عند انتهاء المدة |
| favorites | مركب | users | اهتمامات | — | مع المستخدم |
| downloads | id | users | سلوك | — | إخفاء الهوية |
| community_posts | id | users, projects | محتوى | — | إخفاء ثم حذف |
| comments | id | posts, users | محتوى | — | تتابعي |
| reports | id | users | هوية المبلّغ | — | سنة بعد الإغلاق |
| subscriptions | id | users | مرجع المزود | — | تبقى دون ربط بالهوية |
| payments | id | subscriptions | مبالغ؛ **لا بيانات بطاقة** | — | حسب مدة الحفظ النظامية |
| usage_limits | مركب | users | — | — | بعد 13 شهرًا |
| audit_logs | id | — | IP | — | إضافة فقط؛ مدة محددة |

**الحقول والفهارس:** انظر ملف SQL. **النسخ:** نسخة يومية كاملة + استرجاع لنقطة زمنية (PITR)، احتفاظ 30 يومًا، نسخ S3 بإصدارات، وتجربة استرجاع شهرية. الهدف المقترح: RPO ‏15 دقيقة وRTO ‏4 ساعات. عند الاسترجاع يعاد تطبيق طلبات الحذف.
