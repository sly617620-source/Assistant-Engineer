# MVASSIST (AutoLISP / Visual LISP)
**الحالة: فُحص توازن الأقواس فقط. لم يُشغَّل داخل AutoCAD.** جرّبه على نسخة من الرسم.

## المتطلبات
| البيئة | الحالة |
|---|---|
| AutoCAD Windows 2021 فأحدث | مستهدف (يدعم UTF-8)، غير مختبر |
| AutoCAD Windows 2018–2020 | مستهدف؛ قد تظهر العربية مشوهة، فاحفظ الملف بترميز Windows-1256 |
| AutoCAD LT / Mac / الويب | غير مدعوم (يعتمد على ActiveX) |

## التحميل
1. اكتب `APPLOAD` واختر `mvassist.lsp`. للتحميل التلقائي أضفه إلى Startup Suite.
2. أضف مجلده إلى Trusted Locations إن ظهر تحذير الأمان (`SECURELOAD`).

## الأوامر
| الأمر | الوظيفة |
|---|---|
| `MVASSIST` | القائمة: Switch / Auto / Batch / Check / eXit |
| `SMARTVIEW` | تبديل Plan/Elevation/Section لكتلة |
| `AUTOVIEW` | تبديل كل الكتل حسب طبقة تحوي PLAN أو ELEV أو SECT |
| `BATCHINSERT` | إدراج كل DWG في مجلد (شبكة من 5 أعمدة بإحداثيات WCS) |

## أمثلة الأخطاء
| الرسالة | السبب والحل |
|---|---|
| Not a dynamic block or no visibility property | كتلة عادية: أضف Visibility Parameter في Block Editor |
| State not found: Section | سمِّ الحالات Plan وElevation وSection |
| Switch failed | غالبًا طبقة مقفلة |
| سجل `mvassist-failures.log` | ملف تالف أو مرجع دائري؛ السجل في مجلد TEMP |

إذا كان تعريف بالاسم نفسه موجودًا في الرسم فسيستخدم AutoCAD التعريف الموجود لا الملف.

## الديناميكية مقابل العادية
العادية هندسة ثابتة يمكن تحريكها وتدويرها وعكسها فقط. الديناميكية تحوي Parameters وActions (Stretch وFlip وVisibility) تُنشأ في Block Editor. هذا الكود لا ينشئها، بل يبدل حالاتها.

## ما يجب اختباره في AutoCAD
تحميل الملف وظهور العربية؛ قراءة `IsDynamicBlock` و`AllowedValues` على كل إصدار؛ كتل معدلة (أسماء `*U`)؛ طبقات مقفلة ومجمدة؛ إلغاء بـ Esc؛ التراجع بـ U؛ UCS مدار؛ Paper Space؛ مسارات بأسماء عربية؛ الحفظ وإعادة الفتح.
