#!/bin/zsh

set -euo pipefail

if [[ -z "${JAVA_HOME:-}" || ! -x "${JAVA_HOME}/bin/java" ]]; then
  for JAVA_CANDIDATE in \
    /opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home \
    /usr/local/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home \
    /opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home \
    /usr/local/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home; do
    if [[ -x "${JAVA_CANDIDATE}/bin/java" ]]; then
      JAVA_HOME="$JAVA_CANDIDATE"
      break
    fi
  done
fi

if [[ -n "${JAVA_HOME:-}" && -x "${JAVA_HOME}/bin/java" ]]; then
  export JAVA_HOME
  export PATH="${JAVA_HOME}/bin:${PATH}"
else
  print -u2 "Non se atopou Java (OpenJDK 21/17). Instálao ou configura JAVA_HOME antes de compilar Android."
  exit 1
fi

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
BUILD_NUMBER=$(print -r -- "$PUBSPEC_VERSION" | sed 's/.*+//')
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
  EXISTING_RELEASE=1
else
  EXISTING_RELEASE=0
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
IOS_IPA="$RELEASE_DIR/AndenLibre-${VERSION}-iOS-iPadOS-build${BUILD_NUMBER}.ipa"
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

python3 - "$VERSION" "$BUILD_NUMBER" "$IOS_IPA" <<'PY'
import json
import os
import sys
from datetime import date

version, build_number, ipa_path = sys.argv[1:]
source_path = "altstore/classic.json"
with open(source_path, encoding="utf-8") as source_file:
    source = json.load(source_file)

app = next(app for app in source["apps"] if app["bundleIdentifier"] == "com.rprieto.andenlibre")
entry = next(entry for entry in app["versions"] if entry["version"] == version)
ipa_name = f"AndenLibre-{version}-iOS-iPadOS-build{build_number}.ipa"
entry.update({
    "buildVersion": build_number,
    "date": date.today().isoformat(),
    "downloadURL": f"https://github.com/wtfroichi/AndenLibre/releases/download/{version}/{ipa_name}",
    "size": os.path.getsize(ipa_path),
    "localizedDescription": f"AndénLibre {version} (build {build_number}): vidro refinado, histórico de viaxes, correccións dos widgets, idiomas e inicio de sesión."
})

with open(source_path, "w", encoding="utf-8") as source_file:
    json.dump(source, source_file, ensure_ascii=False, indent=2)
    source_file.write("\n")
PY

print "Compilando macOS…"
flutter build macos --release --dart-define-from-file=.env.json
MAC_APP=$(find build/macos/Build/Products/Release -maxdepth 1 -name '*.app' -print -quit)
if [[ -z "$MAC_APP" ]]; then
  print -u2 "Non se atopou a aplicación macOS compilada."
  exit 1
fi
ditto -c -k --sequesterRsrc --keepParent "$MAC_APP" "$MAC_ZIP"

git add -u
git add altstore/classic.json build/web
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
if [[ "$EXISTING_RELEASE" == "1" ]]; then
  gh release upload "$VERSION" \
    "$ANDROID_APK" \
    "$IOS_IPA" \
    "$MAC_ZIP" \
    "$WEB_ZIP" \
    --clobber
  gh release edit "$VERSION" --title "AndénLibre $VERSION" --notes "$RELEASE_NOTES"
else
  gh release create "$VERSION" \
    "$ANDROID_APK" \
    "$IOS_IPA" \
    "$MAC_ZIP" \
    "$WEB_ZIP" \
    --title "AndénLibre $VERSION" \
    --notes "$RELEASE_NOTES"
fi

PUBLISHED=1
print "Release $VERSION publicada correctamente."
