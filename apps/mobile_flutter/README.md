# تطبيق Flutter
**الحالة: لم يُترجم ولم يُشغَّل (Flutter SDK غير متوفر في بيئة الإعداد).** توقع احتمال أخطاء ترجمة أولى.

```bash
cd apps/mobile_flutter
flutter create --platforms=android,ios,web --org com.example .   # ينشئ مجلدات المنصات
rm -f test/widget_test.dart                                      # اختبار القالب الافتراضي
flutter pub get && flutter analyze && flutter test
flutter run -d chrome --web-port 8080 --dart-define=API_URL=http://localhost:8000/api/v1
```
محاكي أندرويد: استخدم `http://10.0.2.2:8000/api/v1` (يتطلب السماح بـ HTTP للتطوير فقط، وإذن INTERNET في المانيفست للإصدار).

الأيقونات بعد `flutter create` (من جذر المشروع):
```bash
G=assets/branding/generated-icons
cp -r $G/android/res/. apps/mobile_flutter/android/app/src/main/res/
cp -r $G/ios/AppIcon.appiconset/. apps/mobile_flutter/ios/Runner/Assets.xcassets/AppIcon.appiconset/
cp $G/web/favicon.ico apps/mobile_flutter/web/favicon.png
cp $G/web/maskable-192.png apps/mobile_flutter/web/icons/Icon-maskable-192.png
cp $G/web/maskable-512.png apps/mobile_flutter/web/icons/Icon-maskable-512.png
cp $G/sizes/icon-192.png apps/mobile_flutter/web/icons/Icon-192.png
cp $G/sizes/icon-512.png apps/mobile_flutter/web/icons/Icon-512.png
```
Splash الأصلية للنظام: اضبطها باستخدام `splash.png` و`splash-android12.png` (يدويًا أو بحزمة flutter_native_splash). الموجود في الكود شاشة بداية داخل Flutter.

**لماذا Riverpod؟** كود أقل من Bloc لحالات الجلب (`AsyncValue` يغطي التحميل والخطأ)، واستبدال التبعيات في الاختبار سهل. Bloc أنسب إن احتاج الفريق تتبعًا صارمًا للأحداث.
