#!/bin/zsh
set -e

# 1. Input de versión e notas
echo "Introduce o número da release (ex: v0.2.0):"
read VERSION

if [ -z "$VERSION" ]; then
  echo "❌ Erro: Tes que introducir un número de versión."
  exit 1
fi

echo "Describe brevemente as novidades (preme Enter para usar o texto por defecto):"
read NOVIDADES

if [ -z "$NOVIDADES" ]; then
  NOVIDADES="Nova versión de AndénLibre con melloras xerais, novos temas, mapas renovados e correccións de erros."
fi

# 2. Limpar compilacións e temporais anteriores
echo "🧹 Limpando compilacións anteriores..."
rm -rf /tmp/Payload
rm -f /tmp/AndenLibre-iOS-iPadOS.ipa
rm -f /tmp/AndenLibre-macOS.zip
rm -f /tmp/AndenLibre-Web.zip

# 3. Compilar as 4 plataformas
echo "🌐 Compilando (1/4) Web..."
flutter build web --release --dart-define-from-file=.env.json
cd build/web
zip -r -q /tmp/AndenLibre-Web.zip .
cd - > /dev/null
echo "✅ Web lista!"

echo "🤖 Compilando (2/4) Android (APK)..."
flutter build apk --release --dart-define-from-file=.env.json
echo "✅ Android listo!"

echo "📱 Compilando (3/4) iOS / iPadOS (IPA sen asinar)..."
flutter build ios --release --dart-define-from-file=.env.json --no-codesign
mkdir -p /tmp/Payload
cp -r build/ios/iphoneos/Runner.app /tmp/Payload/
cd /tmp
zip -r -q AndenLibre-iOS-iPadOS.ipa Payload
rm -rf /tmp/Payload
cd - > /dev/null
echo "✅ iOS/iPadOS listo!"

echo "💻 Compilando (4/4) macOS (APP sen asinar)..."
flutter build macos --release --dart-define-from-file=.env.json
MAC_APP=$(find build/macos/Build/Products/Release -maxdepth 1 -name "*.app" | head -n 1)
ditto -c -k --sequesterRsrc --keepParent "$MAC_APP" /tmp/AndenLibre-macOS.zip
echo "✅ macOS listo!"

# 4. Gardar cambios e build/web no repositorio (Commit + Push)
echo "📦 Subindo código e build web ao repositorio (git add, commit, push)..."
git add .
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

* **Android (\`AndenLibre-Android.apk\`):** Descarga e instala o APK directamente no teu teléfono ou tableta.
* **iOS / iPadOS (\`AndenLibre-iOS-iPadOS.ipa\`):** Instala o ficheiro usando **Sideloadly** ou **AltStore** co teu Apple ID.
* **macOS (\`AndenLibre-macOS.zip\`):** Descomprime o ZIP, move a app a *Aplicacións* e ábrea facendo **clic dereito > Abrir** a primeira vez (se macOS avisa de que está danada, executa \`xattr -cr /Applications/AndenLibre.app\` no terminal).
* **Web (\`AndenLibre-Web.zip\`):** Arquivos estáticos listos para despregar en calquera servidor web."

# 6. Crear Release en GitHub cos 4 instaladores
echo "🚀 Publicando Release $VERSION en GitHub..."
gh release create "$VERSION" \
  build/app/outputs/flutter-apk/app-release.apk#AndenLibre-Android.apk \
  /tmp/AndenLibre-iOS-iPadOS.ipa#AndenLibre-iOS-iPadOS.ipa \
  /tmp/AndenLibre-macOS.zip#AndenLibre-macOS.zip \
  /tmp/AndenLibre-Web.zip#AndenLibre-Web.zip \
  --title "AndénLibre $VERSION" \
  --notes "$DESCRICION"

# Limpar temporais finais
rm -f /tmp/AndenLibre-iOS-iPadOS.ipa /tmp/AndenLibre-macOS.zip /tmp/AndenLibre-Web.zip

echo "🎉 Release $VERSION publicada con éxito!"
