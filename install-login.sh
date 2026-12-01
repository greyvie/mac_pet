#!/bin/sh
# Makes Mac Pet start automatically when you log in.
set -e
cd "$(dirname "$0")"
BIN="$(pwd)/MacPet"
PLIST="$HOME/Library/LaunchAgents/com.greyvie.macpet.plist"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.greyvie.macpet</string>
  <key>ProgramArguments</key><array><string>$BIN</string></array>
  <key>RunAtLoad</key><true/>
</dict></plist>
PL
launchctl unload "$PLIST" 2>/dev/null || true
launchctl load "$PLIST"
echo "Mac Pet will now start at login. To undo: launchctl unload $PLIST && rm $PLIST"
