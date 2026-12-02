#!/usr/bin/env bash
# Production build: Android (AAB + APK) va iOS — kichik hajmda.
#   --obfuscate           Dart kodini chalkashtiradi (hajm kichrayadi, kodni o'qish qiyinlashadi)
#   --split-debug-info    debug belgilarini ilovadan chiqarib, build/symbols'ga saqlaydi
#                         (crash log'larni o'qish uchun SAQLAB QO'YING: flutter symbolize)
#   --target-platform     faqat ARM (x86_64 emulyator kodi tashlab yuboriladi)
#   --split-per-abi       APK har protsessor uchun alohida (telefonga faqat bittasi kerak)
set -euo pipefail
cd "$(dirname "$0")"

SYMBOLS=build/symbols
# Faqat haqiqiy telefon protsessorlari (ARM). x86_64 — faqat emulyator uchun, release'da kerak emas
ANDROID_TARGETS=android-arm,android-arm64
flutter pub get

echo "== Android App Bundle (Google Play)"
flutter build appbundle --release --target-platform=$ANDROID_TARGETS --obfuscate --split-debug-info=$SYMBOLS/android

echo "== Android APK (to'g'ridan-to'g'ri o'rnatish)"
flutter build apk --release --target-platform=$ANDROID_TARGETS --split-per-abi --obfuscate --split-debug-info=$SYMBOLS/android

echo "== iOS (Xcode'da Product > Archive orqali yuklanadi)"
if [[ "$(uname)" == "Darwin" ]]; then
  flutter build ipa --release --obfuscate --split-debug-info=$SYMBOLS/ios || \
    flutter build ios --release --no-codesign --obfuscate --split-debug-info=$SYMBOLS/ios
fi

echo
echo "Tayyor fayllar:"
ls -lh build/app/outputs/bundle/release/*.aab build/app/outputs/flutter-apk/app-*-release.apk 2>/dev/null
ls -lh build/ios/ipa/*.ipa 2>/dev/null || true
