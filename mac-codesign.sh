#!/bin/zsh
set -e

echo "Asinando a app de macOS localmente..."
# Busca automaticamente o nome do .app xerado en macOS e asínao localmente
MAC_APP=$(find build/macos/Build/Products/Release -maxdepth 1 -name "*.app" | head -n 1)
codesign --force --deep --sign - "$MAC_APP"

cd build/macos/Build/Products/Release
zip -r -q AndenLibre-macos.zip "$(basename "$MAC_APP")"
cd - > /dev/null
echo "Feito! O arquivo asinado está en: build/macos/Build/Products/Release/AndenLibre-macos.zip"