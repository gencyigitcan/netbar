#!/bin/bash
# NetBar DMG Oluşturma Betiği
# Bu betik projeyi derler ve dağıtılabilir bir .dmg dosyası oluşturur.

set -e

APP_NAME="NetBar"
BUILD_DIR=".build/release"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
DMG_NAME="${APP_NAME}_Installer.dmg"

echo "🚀 NetBar derleniyor (Release modu)..."
swift build -c release

echo "📦 .app yapısı oluşturuluyor..."
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

# Çalıştırılabilir dosyayı kopyala
cp "$BUILD_DIR/$APP_NAME" "$APP_DIR/Contents/MacOS/"

# Eğer AppIcon mevcutsa Bundle'a kopyala
if [ -f "AppIcon.icns" ]; then
    cp "AppIcon.icns" "$APP_DIR/Contents/Resources/"
fi

# Info.plist oluştur
cat > "$APP_DIR/Contents/Info.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>com.yigitcangenc.netbar</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleVersion</key>
    <string>1.0.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
</dict>
</plist>
PLIST

echo "💿 DMG İstemcisi hazırlanıyor (create-dmg kullanılarak - brew install create-dmg gerekebilir)..."

# Eğer create-dmg yoksa klasik yöntemle yap
if ! command -v create-dmg &> /dev/null; then
    echo "⚠️ 'create-dmg' bulunamadı, standart hdiutil kullanılıyor..."
    rm -f "$DMG_NAME"
    
    TMP_DMG_DIR="dmg_tmp"
    rm -rf "$TMP_DMG_DIR"
    mkdir -p "$TMP_DMG_DIR"
    
    cp -R "$APP_DIR" "$TMP_DMG_DIR/"
    ln -s /Applications "$TMP_DMG_DIR/Applications"
    
    hdiutil create -volname "$APP_NAME" -srcfolder "$TMP_DMG_DIR" -ov -format UDZO "$DMG_NAME"
    rm -rf "$TMP_DMG_DIR"
else
    rm -f "$DMG_NAME"
    create-dmg \
      --volname "${APP_NAME} Installer" \
      --window-pos 200 120 \
      --window-size 600 400 \
      --icon-size 100 \
      --icon "${APP_NAME}.app" 150 190 \
      --hide-extension "${APP_NAME}.app" \
      --app-drop-link 450 190 \
      "${DMG_NAME}" \
      "$APP_DIR"
fi

echo "✅ DMG başarıyla oluşturuldu: $DMG_NAME"
