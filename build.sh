#!/bin/zsh
set -e

echo "Limpando compilacións anteriores..."
rm -rf build/ios/iphoneos/Payload
rm -rf build/ios/iphoneos/app-unsigned.ipa
rm -rf build/ios/iphoneos/Runner.app
rm -rf build/macos/Build/Products/Release/app-macos.zip

echo "Compilando Web..."
flutter build web --release --dart-define-from-file=.env.json
echo "Feito!"

echo "Compilando Android (APK)..."
flutter build apk --release --dart-define-from-file=.env.json
echo "Feito!"

echo "Compilando iOS / iPadOS (IPA sen asinar)..."
flutter build ios --release --dart-define-from-file=.env.json --no-codesign
mkdir -p build/ios/iphoneos/Payload
cp -r build/ios/iphoneos/Runner.app build/ios/iphoneos/Payload/
cd build/ios/iphoneos
zip -r -q app-unsigned.ipa Payload
cd ..
cd ..
cd ..
echo "Feito!"

echo "Compilando macOS (APP sen asinar)..."
flutter build macos --release --dart-define-from-file=.env.json
echo "Feito!"

echo "TODO LISTO:"
echo " - Web:     build/web/"
echo " - Android: build/app/outputs/flutter-apk/app-release.apk"
echo " - iOS/iPad:build/ios/iphoneos/app-unsigned.ipa"
echo " - macOS:   build/macos/Build/Products/Release/app-macos.zip"