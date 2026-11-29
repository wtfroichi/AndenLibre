#!/bin/zsh
set -euo pipefail

VERSION="${1:-}"
if [[ -z "$VERSION" ]]; then
  read -r "VERSION?Introduce a versión de release (por exemplo, 1.0.3): "
fi

if [[ ! "$VERSION" =~ '^([0-9]+\.[0-9]+\.[0-9]+)$' ]]; then
  print -u2 "Versión non válida: usa o formato 1.0.3."
  exit 1
fi
BASE_VERSION="$VERSION"

PUBSPEC_VERSION=$(sed -n 's/^version: *//p' pubspec.yaml | head -n 1)
PUBSPEC_BASE=$(print -r -- "$PUBSPEC_VERSION" | sed 's/+.*//')
if [[ "$PUBSPEC_BASE" != "$BASE_VERSION" ]]; then
  print -u2 "A versión de pubspec.yaml ($PUBSPEC_VERSION) non corresponde a $VERSION."
  exit 1
fi

if [[ ! -f .env.json ]]; then
  print -u2 "Falta .env.json, necesario para compilar a aplicación."
  exit 1
fi
if ! gh auth status >/dev/null 2>&1; then
  print -u2 "Inicia sesión en GitHub con gh auth login antes de publicar."
  exit 1
fi
if ! git ls-remote origin HEAD >/dev/null 2>&1; then
  print -u2 "Non hai conexión co repositorio de GitHub. Non se iniciou a release."
  exit 1
fi
if gh release view "$VERSION" >/dev/null 2>&1; then
  print -u2 "Xa existe a release $VERSION en GitHub."
  exit 1
fi
REMOTE_TAG_EXISTS=0
if git ls-remote --exit-code --tags origin "refs/tags/$VERSION" >/dev/null 2>&1; then
  REMOTE_TAG_EXISTS=1
fi
if [[ "$(git branch --show-current)" != "main" ]]; then
  print -u2 "Cambia á rama main antes de publicar."
  exit 1
fi
if ! git diff --cached --quiet; then
  print -u2 "Hai cambios xa preparados en Git. Retíraos do staging antes de publicar."
  exit 1
fi

NOTES="${2:-}"
if [[ -z "$NOTES" && -t 0 ]]; then
  read -r "NOTES?Describe brevemente as novidades: "
fi
if [[ -z "$NOTES" ]]; then
  NOTES="Correccións e melloras de estabilidade en AndénLibre."
fi

RELEASE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/andenlibre-release-${VERSION}.XXXXXX")
PUBLISHED=0
cleanup_release_dir() {
  if [[ "$PUBLISHED" == "1" ]]; then
    rm -rf -- "$RELEASE_DIR"
  else
    print "Os artefactos de diagnóstico consérvanse en $RELEASE_DIR"
  fi
}
trap cleanup_release_dir EXIT

WEB_ZIP="$RELEASE_DIR/AndenLibre-${VERSION}-Web.zip"
ANDROID_APK="$RELEASE_DIR/AndenLibre-${VERSION}-Android.apk"
IOS_IPA="$RELEASE_DIR/AndenLibre-${VERSION}-iOS-iPadOS.ipa"
MAC_ZIP="$RELEASE_DIR/AndenLibre-${VERSION}-macOS.zip"

print "Compilando web…"
flutter build web --release --dart-define-from-file=.env.json
(cd build/web && zip -r -q "$WEB_ZIP" .)

print "Compilando Android…"
flutter build apk --release --dart-define-from-file=.env.json
cp build/app/outputs/flutter-apk/app-release.apk "$ANDROID_APK"

print "Compilando iOS/iPadOS…"
flutter build ios --release --dart-define-from-file=.env.json --no-codesign
mkdir -p "$RELEASE_DIR/Payload"
cp -R build/ios/iphoneos/Runner.app "$RELEASE_DIR/Payload/"
(cd "$RELEASE_DIR" && zip -r -q "$IOS_IPA" Payload)

print "Compilando macOS…"
flutter build macos --release --dart-define-from-file=.env.json
MAC_APP=$(find build/macos/Build/Products/Release -maxdepth 1 -name '*.app' -print -quit)
if [[ -z "$MAC_APP" ]]; then
  print -u2 "Non se atopou a aplicación macOS compilada."
  exit 1
fi
ditto -c -k --sequesterRsrc --keepParent "$MAC_APP" "$MAC_ZIP"

git add \
  .gitignore \
  .env.template \
  altstore/classic.json \
  android/app/build.gradle.kts \
  android/app/src/main/AndroidManifest.xml \
  ios/Runner.xcodeproj/project.pbxproj \
  ios/Runner/AppDelegate.swift \
  ios/ShareExtension/ShareViewController.swift \
  lib/core/constants/app_strings.dart \
  lib/core/theme/app_theme.dart \
  lib/features/4_settings/settings_screen.dart \
  lib/main.dart \
  lib/services/pkpass_parser_service.dart \
  lib/services/settings_service.dart \
  lib/services/sharing_service.dart \
  lib/services/ticket_reminder_service.dart \
  macos/Flutter/GeneratedPluginRegistrant.swift \
  ios/Runner/Info.plist \
  lib/features/1_import/import_screen.dart \
  lib/features/2_tickets/ticket_detail_sheet.dart \
  lib/features/2_tickets/tickets_screen.dart \
  lib/models/ticket_model.dart \
  lib/services/pdf_ticket_parser_service.dart \
  pubspec.yaml \
  pubspec.lock \
  release.sh \
  build/web
git diff --cached --check -- . ':(exclude)build/web/**'
git commit -m "Release $VERSION: $NOTES"
git push origin main
if [[ "$REMOTE_TAG_EXISTS" == "1" ]]; then
  git tag --force "$VERSION"
  git push --force origin "refs/tags/$VERSION"
else
  git tag "$VERSION"
  git push origin "refs/tags/$VERSION"
fi

RELEASE_NOTES="## Novidades en $VERSION

$NOTES

Paquetes dispoñibles para Android, iOS/iPadOS, macOS e web. A aplicación iOS/iPadOS publícase sen asinar."
gh release create "$VERSION" \
  "$ANDROID_APK" \
  "$IOS_IPA" \
  "$MAC_ZIP" \
  "$WEB_ZIP" \
  --title "AndénLibre $VERSION" \
  --notes "$RELEASE_NOTES"

PUBLISHED=1
print "Release $VERSION publicada correctamente."
