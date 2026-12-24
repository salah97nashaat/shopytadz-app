# دليل تشغيل ونشر تطبيق ShopyTadz (السيرفر المجاني + أبل ستور)

## 1. تفعيل السيرفر المجاني (Supabase — مثل تطبيق زاد)
1. ادخل على [supabase.com](https://supabase.com) وأنشئ مشروعاً مجانياً جديداً باسم `shopytadz` (اختر منطقة قريبة مثل `eu-central-1` Frankfurt).
2. من القائمة الجانبية افتح **SQL Editor** ← **New Query** ← الصق كامل محتوى الملف `supabase/schema.sql` واضغط **Run**.
3. **خطوة مهمة جداً لتسجيل الدخول بالرقم السوري بدون رسائل SMS:**
   - افتح **Authentication** ← **Providers** ← **Email**.
   - أوقف خيار **Confirm email** (اجعله OFF) واضغط Save.
4. افتح **Settings** ← **API** وانسخ:
   - `Project URL`
   - `anon / publishable key`
5. ضع القيمتين داخل `lib/core/config/app_config.dart` مكان `supabaseUrl` و `supabaseAnonKey`.
6. (اختياري) لجعل حسابك مديراً (Admin) تظهر له لوحة مراجعة البلاغات:
   - بعد تسجيل حسابك في التطبيق، نفّذ في SQL Editor:
   ```sql
   update public.profiles set role = 'admin' where phone = '+9639XXXXXXXX';
   ```

---

## 2. نص الملاحظة الجاهزة لفريق مراجعة أبل (App Store Review Notes)
عند إعادة إرسال النسخة `2.0.0 (5)` على App Store Connect، ضع النص التالي في خانة **Review Notes** + بيانات الحساب التجريبي:

```text
Hello App Review Team,

This is a completely rebuilt version (2.0.0) of ShopyTadz.
Our previous submission (1.0) in June/July 2025 was rejected under Guideline 5.0 (U.S. Syrian Sanctions Regulations), and your team invited us to resubmit if U.S. sanctions restrictions were lifted.

Please note:
1. Following Executive Order 14312 and OFAC's removal of the comprehensive Syrian Sanctions Regulations (SySR) in 2025, general consumer apps and software for Syrian users are permitted.
2. ShopyTadz is a 100% free community classifieds bulletin board (Real Estate, Cars, Electronics, Equipment, Private Tutors, and Jobs). It contains NO auctions, NO financial transactions, NO payment processing, and NO affiliation with any sanctioned or designated individuals or entities.
3. Full guest browsing is enabled without login. Users can also report listings, block users, and permanently delete their accounts directly inside the app (Profile -> حذف الحساب نهائياً).

Demo Account for Review (Syrian phone format):
Phone: 0999000111
Password: Demo1234

Thank you for re-reviewing our app!
```

---

## 3. قبل رفع نسخة iOS على App Store Connect
- تأكد من مطابقة الـ **Bundle ID** الموجود في App Store Connect (`App Information -> Bundle ID`) داخل `ios/Runner.xcodeproj/project.pbxproj` وملف `ExportOptions.plist` (أعطني الـ Bundle ID وسأضبط لك ملف `ios-release.yml` بالكامل كما في تطبيق زاد!).
