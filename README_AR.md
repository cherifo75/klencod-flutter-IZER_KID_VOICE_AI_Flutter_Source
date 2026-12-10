# IZER KID VOICE AI — Flutter Android starter

هذا المشروع يوفّر تغييراً مباشراً لنبرة الصوت أثناء الكلام على Android، باستخدام Flutter للواجهة وKotlin لمحرك الصوت.

## المتطلبات
- Flutter 3.24 أو أحدث (يفضّل إصدار Stable حديث).
- Android SDK مع Android 6.0 (API 23) أو أحدث.
- جهاز Android حقيقي وميكروفون.
- سماعات رأس موصى بها بشدة لتجنب رجوع الصوت إلى الميكروفون.

## طريقة إنشاء المشروع داخل KlenCodeIDE
1. افتح Terminal في KlenCodeIDE وأنشئ مشروع Flutter:
   ```bash
   flutter create --platforms=android --org com.izer izer_kid_voice_ai
   ```
2. فك ضغط هذا الأرشيف.
3. انسخ `pubspec.yaml` و`lib/` و`test/` إلى جذر مشروع Flutter الناتج، مع استبدال الملفات الموجودة.
4. انسخ محتويات مجلد `android/` إلى مجلد `android/` في مشروع Flutter، واسمح باستبدال الملفات المحددة.
5. إذا كان اسم الحزمة الذي أنشأه Flutter مختلفاً، اجعل مسار Kotlin:
   `android/app/src/main/kotlin/com/izer/kidvoice/MainActivity.kt`
   واسم الحزمة في أول الملف `com.izer.kidvoice`.
6. نفّذ:
   ```bash
   flutter pub get
   flutter analyze
   flutter test
   flutter run
   ```

## البناء
```bash
flutter build apk --debug
```
الملف الناتج عادة:
`build/app/outputs/flutter-apk/app-debug.apk`

## ملاحظات مهمة
- هذا إصدار Android أولي؛ لا يعمل كمغير صوت عام داخل كل تطبيقات الهاتف أو المكالمات. يلتقط الميكروفون ويشغّل الصوت المعدّل داخل التطبيق نفسه.
- يجب منح إذن الميكروفون عند الطلب.
- استخدم سماعات رأس. تشغيل الصوت عبر مكبر الهاتف قد يسبب صدى أو صفيراً.
- تغيير النبرة يعتمد على `AudioTrack` و`PlaybackParams` في Android API 23+؛ بعض الأجهزة قد لا تدعم نفس الجودة أو التأخير.
- لا يوجد تسجيل أو رفع صوت أو اتصال بخادم. المعالجة محلية.
- زر إيقاف التطبيق يحرر موارد التسجيل والتشغيل.
