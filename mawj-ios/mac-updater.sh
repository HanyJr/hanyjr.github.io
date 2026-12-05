#!/bin/bash
# Mawj auto-download for Sideloadly (Mac).
# Keeps ~/Mawj/Mawj-iOS.ipa up to date. Sideloadly's auto-refresh then installs the newest Mawj.
set -e
DIR="$HOME/Mawj"
mkdir -p "$DIR"
cat > "$DIR/update.sh" <<'EOS'
#!/bin/bash
DIR="$HOME/Mawj"; SITE="https://hanyjr.github.io/mawj-ios"
JSON=$(curl -fsSL "$SITE/version.json?t=$(date +%s)") || exit 0
NEW=$(echo "$JSON" | grep -o '"build": *[0-9]*' | grep -o '[0-9]*$')
FILE=$(echo "$JSON" | grep -o '"file": *"[^"]*"' | sed 's/.*"file": *"//; s/"$//')
[ -z "$FILE" ] && FILE="Mawj-iOS.ipa"
OLD=$(cat "$DIR/.build" 2>/dev/null || echo 0)
if [ -n "$NEW" ] && [ "$NEW" -gt "$OLD" ]; then
  if curl -fsSL -o "$DIR/.Mawj-new.ipa" "$SITE/$FILE"; then
    rm -f "$DIR"/Mawj-[0-9]*.ipa
    cp -f "$DIR/.Mawj-new.ipa" "$DIR/$FILE"
    # Sideloadly refreshes from one fixed file, so this copy keeps the same name every time.
    mv -f "$DIR/.Mawj-new.ipa" "$DIR/Mawj-iOS.ipa"
    echo "$NEW" > "$DIR/.build"
    [ "$OLD" != "0" ] && osascript -e "display notification \"$FILE is downloaded. Sideloadly installs it at the next refresh, or press Start now.\" with title \"Mawj update\"" || true
  fi
fi
EOS
chmod +x "$DIR/update.sh"
PLIST="$HOME/Library/LaunchAgents/io.github.hanyjr.mawj-update.plist"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<EOP
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>io.github.hanyjr.mawj-update</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$DIR/update.sh</string></array>
  <key>StartInterval</key><integer>14400</integer>
  <key>RunAtLoad</key><true/>
</dict></plist>
EOP
launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
"$DIR/update.sh"
echo ""
echo "✅ Mawj auto-download is on. The newest IPA is always at: $DIR/Mawj-iOS.ipa"
echo "Next: in Sideloadly, drag $DIR/Mawj-iOS.ipa in once, turn the round refresh button blue, and press Start."
open "$DIR"
