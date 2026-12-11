# CodeCraft QR Studio

Example app for the `codecraft_qr` SDK. Dark Material 3 UI with a Content → Design → Generate flow, scanner, history, export and batch tools. Everything runs on the device.

```bash
flutter pub get
flutter run
```

Android needs `minSdk 24` (edit `android/app/build.gradle.kts`: `minSdk = 24`). iOS needs a deployment target of 15.5 or higher (`ios/Podfile`: `platform :ios, '15.5'`, and the Runner target in Xcode).
