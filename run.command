#!/bin/zsh
set -e

echo "========================================"
echo "         macOS App Cloner"
echo "========================================"
echo ""

# 1. Ask for exact app name
printf "Which app do you want to clone? (Enter exact name, e.g. ChatGPT): "
read -r RAW_APP_NAME
APP_NAME="${RAW_APP_NAME%.app}"
APP_NAME="${APP_NAME#"${APP_NAME%%[![:space:]]*}"}"
APP_NAME="${APP_NAME%"${APP_NAME##*[![:space:]]}"}"

if [[ -z "$APP_NAME" ]]; then
  echo "❌ Error: App name cannot be empty."
  exit 1
fi

SRC_APP="/Applications/${APP_NAME}.app"
if [[ ! -d "$SRC_APP" ]]; then
  echo "❌ Error: '$SRC_APP' not found."
  echo "Make sure the app is installed in /Applications and the name matches exactly."
  exit 1
fi

# 2. Ask for clone number
printf "What is the clone number? (e.g. 2, 3) [2]: "
read -r CLONE_NUM
CLONE_NUM="${CLONE_NUM:-2}"

if [[ ! "$CLONE_NUM" =~ ^[0-9A-Za-z_-]+$ ]]; then
  echo "❌ Error: Invalid clone number '$CLONE_NUM'."
  exit 1
fi

DST_APP="/Applications/${APP_NAME} ${CLONE_NUM}.app"
if [[ -e "$DST_APP" ]]; then
  echo "❌ Error: '$DST_APP' already exists."
  exit 1
fi

CLONE_KEY="${APP_NAME// /}${CLONE_NUM}"
CLONE_DIR="$HOME/AppClones/${CLONE_KEY}"

echo ""
echo "📦 Cloning '${APP_NAME}.app' -> '${APP_NAME} ${CLONE_NUM}.app'..."
cp -R "$SRC_APP" "$DST_APP"

echo "🆔 Updating Bundle ID and Display Name..."
ORIG_ID=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$DST_APP/Contents/Info.plist")
EXEC_NAME=$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$DST_APP/Contents/Info.plist")

/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier ${ORIG_ID}.clone${CLONE_NUM}" "$DST_APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName ${APP_NAME} ${CLONE_NUM}" "$DST_APP/Contents/Info.plist" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string ${APP_NAME} ${CLONE_NUM}" "$DST_APP/Contents/Info.plist"

echo "🔒 Setting up isolated profile at '$CLONE_DIR'..."
mkdir -p "$CLONE_DIR/UserData"
mv "$DST_APP/Contents/MacOS/$EXEC_NAME" "$DST_APP/Contents/MacOS/${EXEC_NAME}.bin"
cat <<EOF > "$DST_APP/Contents/MacOS/$EXEC_NAME"
#!/bin/zsh
CLONE_DIR="\$HOME/AppClones/${CLONE_KEY}"
mkdir -p "\$CLONE_DIR/UserData"
export HOME="\$CLONE_DIR"
exec "\$(dirname "\$0")/${EXEC_NAME}.bin" --user-data-dir="\$CLONE_DIR/UserData" "\$@"
EOF
chmod +x "$DST_APP/Contents/MacOS/$EXEC_NAME"

echo "✍️  Clearing extended attributes and re-signing..."
xattr -cr "$DST_APP"
codesign --force --deep --sign - "$DST_APP"

echo "🚀 Launching '${APP_NAME} ${CLONE_NUM}.app'..."
open -n "$DST_APP"

echo ""
echo "✅ Done!"
echo "   App:  $DST_APP"
echo "   Data: $CLONE_DIR"
