#!/usr/bin/env bash
# Transforma o RustDesk.app compilado no instalador do Suporte Nive para Mac.
# Uso: nive/macos/package.sh <RustDesk.app> <versão> <arm64|x86_64> <saída.pkg>
# O nome, o identificador e o ícone são trocados aqui, e não no projeto do Xcode, para que as
# atualizações do RustDesk entrem sem conflito.
set -euo pipefail

src_app="$1"; version="$2"; arch="$3"; output="$4"
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

app="$work/root/Applications/SuporteNive.app"
mkdir -p "$work/root/Applications"
ditto "$src_app" "$app"
mv "$app/Contents/MacOS/RustDesk" "$app/Contents/MacOS/SuporteNive"

plist="$app/Contents/Info.plist"
set_key() {
  /usr/libexec/PlistBuddy -c "Set :$1 $2" "$plist" 2>/dev/null ||
    /usr/libexec/PlistBuddy -c "Add :$1 string $2" "$plist"
}
set_key CFBundleExecutable SuporteNive
set_key CFBundleName "Suporte Nive"
set_key CFBundleDisplayName "Suporte Nive"
set_key CFBundleIdentifier br.com.nivesistemas.suporte
# Sem isto o Suporte Nive tomaria os links rustdesk:// de quem também tem o RustDesk.
set_key CFBundleURLTypes:0:CFBundleURLName br.com.nivesistemas.suporte
set_key CFBundleURLTypes:0:CFBundleURLSchemes:0 suportenive
set_key NSMicrophoneUsageDescription "Usado só para conversar por voz durante o suporte."

iconset="$work/AppIcon.iconset"
mkdir "$iconset"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$root/res/icon.png" --out "$iconset/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  [ "$double" -gt 512 ] ||
    sips -z "$double" "$double" "$root/res/icon.png" --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$iconset" -o "$app/Contents/Resources/AppIcon.icns"

# Assinatura local: sem conta da Apple. No chip Apple o programa nem abre sem alguma assinatura.
find "$app/Contents/Frameworks" -maxdepth 1 \( -name '*.framework' -o -name '*.dylib' \) -print0 |
  xargs -0 -n1 codesign --force --sign -
codesign --force --sign - "$app/Contents/MacOS/service"
codesign --force --sign - --entitlements "$root/flutter/macos/Runner/Release.entitlements" "$app"
codesign --verify --deep --strict "$app"

# Sem isto o instalador atualizaria uma cópia em outra pasta em vez de usar Aplicativos.
pkgbuild --analyze --root "$work/root" "$work/components.plist" >/dev/null
plutil -replace 0.BundleIsRelocatable -bool NO "$work/components.plist"

pkgbuild --root "$work/root" --component-plist "$work/components.plist" \
  --scripts "$here/scripts" --identifier br.com.nivesistemas.suporte --version "$version" \
  --install-location / --ownership recommended "$work/app.pkg"

min_os="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$plist")"
cat > "$work/distribution.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="2">
  <title>Suporte Nive</title>
  <options customize="never" require-scripts="false" hostArchitectures="$arch"/>
  <domains enable_localSystem="true" enable_currentUserHome="false" enable_anywhere="false"/>
  <volume-check><allowed-os-versions><os-version min="$min_os"/></allowed-os-versions></volume-check>
  <choices-outline><line choice="app"/></choices-outline>
  <choice id="app" title="Suporte Nive"><pkg-ref id="br.com.nivesistemas.suporte"/></choice>
  <pkg-ref id="br.com.nivesistemas.suporte" version="$version">app.pkg</pkg-ref>
</installer-gui-script>
XML
productbuild --distribution "$work/distribution.xml" --package-path "$work" "$output"
