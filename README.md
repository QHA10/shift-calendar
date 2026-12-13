# Shift Calendar | تقويم الورديات

تطبيق مفتوح المصدر (Flutter) لجدولة الورديات وتتبع العمل الإضافي، يعمل على iOS وأندرويد.
Open-source shift calendar and overtime tracker for iOS and Android.

## التشغيل / Run
1. ثبّت Flutter: https://docs.flutter.dev/get-started/install
2. داخل مجلد المشروع شغّل:
```
flutter create .
flutter pub get
flutter run
```
(الأمر `flutter create .` يولّد مجلدات android و ios ولا يمس ملفاتك.)

## البناء / Build
```
flutter build apk      # أندرويد
flutter build ios      # يحتاج Mac و Xcode
```

## المميزات
- عرض شهري بألوان الورديات حسب نمط دوري
- تبديل وردية يوم واحد دون تغيير الجدول
- حساب العمل الإضافي (فوق الدوام الرسمي + ساعات يدوية)
- اليوم السابع على التوالي والإجازات الرسمية السعودية: كل الساعات إضافي
- دوام رمضان الرسمي ٦ ساعات (تقويم أم القرى عبر حزمة hijri)
- النمط الافتراضي: ٧ دوام، ٤ إجازة، ٧ ليل، ٣ إجازة
- البيانات محفوظة على الجهاز فقط

## أفكار للتطوير
ودجت للشاشة الرئيسية، عرض سنوي، قوانين عمل حسب الدولة، تصدير CSV، ربط تقويم الجهاز.

Licensed under MIT.
