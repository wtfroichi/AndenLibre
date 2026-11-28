#!/bin/zsh
set -e

# 1. Input de versión e notas
echo "Introduce o número da release (ex: v0.2.0):"
read VERSION

if [ -z "$VERSION" ]; then
  echo "❌ Erro: Tes que introducir un número de versión."
  exit 1
fi

PUBSPEC_VERSION=$(sed -n 's/^version: \([0-9][^+]*\).*/\1/p' pubspec.yaml)
if [ "$PUBSPEC_VERSION" != "$VERSION" ]; then
  echo "❌ A versión de pubspec.yaml ($PUBSPEC_VERSION) non coincide con $VERSION."
  exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
  echo "❌ Inicia sesión en GitHub con gh auth login antes de publicar."
  exit 1
fi

if ! git ls-remote origin HEAD >/dev/null 2>&1; then
  echo "❌ Non hai conexión co repositorio de GitHub. Non se iniciou a release."
  exit 1
fi

if git ls-remote --exit-code --tags origin "refs/tags/$VERSION" >/dev/null 2>&1; then
  echo "❌ Xa existe a etiqueta $VERSION en GitHub."
  exit 1
fi

if gh release view "$VERSION" >/dev/null 2>&1; then
  echo "❌ Xa existe unha release de GitHub para $VERSION."
  exit 1
fi

echo "Describe brevemente as novidades (preme Enter para usar o texto por defecto):"
read NOVIDADES

if [ -z "$NOVIDADES" ]; then
  NOVIDADES="Nova versión de AndénLibre con melloras xerais, novos temas, mapas renovados e correccións de erros."
fi

# 2. Crear un espazo illado para os paquetes desta release
RELEASE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/andenlibre-release-${VERSION}.XXXXXX")
WEB_ZIP="$RELEASE_DIR/AndenLibre-Web.zip"
IOS_IPA="$RELEASE_DIR/AndenLibre-iOS-iPadOS.ipa"
MAC_ZIP="$RELEASE_DIR/AndenLibre-macOS.zip"
echo "📦 Os paquetes desta release gardaranse en $RELEASE_DIR"

# 3. Compilar as 4 plataformas
echo "🌐 Compilando (1/4) Web..."
flutter build web --release --dart-define-from-file=.env.json
(cd build/web && zip -r -q "$WEB_ZIP" .)
echo "✅ Web lista!"

echo "🤖 Compilando (2/4) Android (APK)..."
flutter build apk --release --dart-define-from-file=.env.json
echo "✅ Android listo!"

echo "📱 Compilando (3/4) iOS / iPadOS (IPA sen asinar)..."
flutter build ios --release --dart-define-from-file=.env.json --no-codesign
mkdir -p "$RELEASE_DIR/Payload"
cp -r build/ios/iphoneos/Runner.app "$RELEASE_DIR/Payload/"
(cd "$RELEASE_DIR" && zip -r -q "$IOS_IPA" Payload)
echo "✅ iOS/iPadOS listo!"

echo "💻 Compilando (4/4) macOS (APP sen asinar)..."
flutter build macos --release --dart-define-from-file=.env.json
MAC_APP=$(find build/macos/Build/Products/Release -maxdepth 1 -name "*.app" | head -n 1)
ditto -c -k --sequesterRsrc --keepParent "$MAC_APP" "$MAC_ZIP"
echo "✅ macOS listo!"

# 4. Gardar cambios e build/web no repositorio (Commit + Push)
echo "📦 Subindo código e build web ao repositorio (git add, commit, push)..."
git add \
  lib/main.dart \
  lib/features/4_settings/settings_screen.dart \
  macos/Runner/Assets.xcassets/AppIcon.appiconset \
  macos/Runner/Base.lproj/MainMenu.xib \
  macos/Runner/MainFlutterWindow.swift \
  pubspec.yaml \
  release.sh \
  build/web
if ! git diff --cached --quiet; then
  git commit -m "Release $VERSION: $NOVIDADES"
  git push
  echo "✅ Código e Web subidos a GitHub!"
else
  echo "ℹ️ Non había cambios novos pendentes de commit, continuando..."
fi

# 5. Texto completo para a Release
DESCRICION="## Novidades en $VERSION

$NOVIDADES

---

### 📦 Ficheiros incluídos e como instalalos

* **Android (\`AndenLibre-${VERSION}-Android.apk\`):** Descarga e instala o APK directamente no teléfono ou na tableta.
* **iOS / iPadOS (\`AndenLibre-${VERSION}-iOS-iPadOS.ipa\`):** Paquete sen asinar para instalar con **Sideloadly** ou **AltStore**.
* **macOS (\`AndenLibre-${VERSION}-macOS.zip\`):** Descomprime o ZIP e move a aplicación a *Aplicacións*.
* **Web (\`AndenLibre-${VERSION}-Web.zip\`):** Arquivos estáticos da aplicación."

echo "🚀 Publicando Release $VERSION en GitHub..."
gh release create "$VERSION" \
  build/app/outputs/flutter-apk/app-release.apk#AndenLibre-${VERSION}-Android.apk \
  "$IOS_IPA#AndenLibre-${VERSION}-iOS-iPadOS.ipa" \
  "$MAC_ZIP#AndenLibre-${VERSION}-macOS.zip" \
  "$WEB_ZIP#AndenLibre-${VERSION}-Web.zip" \
  --title "AndénLibre $VERSION" \
  --notes "$DESCRICION"

echo "🎉 Release $VERSION publicada con éxito! Paquetes: $RELEASE_DIR"
