# الكود والهوية

## 12. Starter Code
| الجزء | المسار | التشغيل | الحالة |
|---|---|---|---|
| Backend | `backend/` | README الرئيسي | 11 اختبارًا ناجحًا |
| ويب | `apps/web/` | README | اختُبر في Chromium بعرض هاتف |
| Flutter | `apps/mobile_flutter/` | README داخله | **لم يُترجم** |
| AutoLISP | `lisp/` | README داخله | **لم يُشغَّل في AutoCAD** |

## 13. استخدام الصورة كشعار وبروفايل وأيقونة
المجلد `assets/branding/`. الأصول تُولّد بـ `python infra/scripts/make_branding.py` (Pillow).
الأيقونات تقص الرمز **دون النص الإنجليزي** وتستبدل خلفية البطاقة بأبيض؛ الرسم والألوان من الأصل.

| الملف | الوظيفة |
|---|---|
| assistant-engineer-logo.jpg | الأصل المرفق (المرجع) |
| original-1024.{jpg,png,webp} | الأصل بثلاث صيغ |
| profile-default.{jpg,webp} | البروفايل الافتراضي (BoxFit.cover) |
| profile-circle.png | قص دائري شفاف |
| community-official-avatar.png | حساب المجتمع الرسمي |
| app-icon-source.{png,jpg} | مصدر الأيقونة |
| splash.png, splash-android12.png | شاشة البداية |
| og-image.jpg | مشاركة اجتماعية 1200×630 وصفحة البورتفوليو |
| generated-icons/sizes/ | 16, 32, 48, 72, 96, 144, 192, 512 بصيغ PNG وJPG وWebP |
| generated-icons/android/res/ | Adaptive Icon؛ الرمز داخل الدائرة الآمنة |
| generated-icons/ios/AppIcon.appiconset/ | أيقونات iOS دون شفافية |
| generated-icons/web/ | favicon وmaskable وapple-touch |

عند 16 و32 بكسل تضيع التفاصيل الدقيقة لأن الشعار تفصيلي؛ يلزم قرارك قبل تبسيطه. افحص الأيقونة على أجهزة حقيقية.
