#!/bin/zsh
# Builds veloctave for every platform into Builds/:
#   veloctave.app                                   macOS, Apple Silicon (ad-hoc signed)
#   linux/veloctave.x86_64                          Linux x86_64 (one file, game data inside)
#   windows/veloctave.exe                           Windows x86_64 (one file, game data inside)
# plus a zip of each for a GitHub release. Uses the Godot in /Applications. The first time,
# and once after a Godot update, it downloads Godot's export templates (about 1 GB, from
# github.com/godotengine) and keeps the three it needs in ~/Library/Application Support/Godot.
set -eu
cd "${0:A:h}"
game="$PWD/Game"
engine="/Applications/Godot.app/Contents/MacOS/Godot"
[[ -x "$engine" ]] || engine="$HOME/Applications/Godot.app/Contents/MacOS/Godot"
if [[ ! -x "$engine" ]]; then
    print -u2 "Godot.app not found in /Applications."
    exit 1
fi
full=$("$engine" --version | head -1)
# 4.8.stable.official.abc123 -> 4.8.stable (the templates folder) and 4.8-stable (the release tag)
ver=$(print -r -- "$full" | sed -E 's/^([0-9]+(\.[0-9]+)*\.[a-z]+[0-9]*).*/\1/')
tag=$(print -r -- "$ver" | sed -E 's/\.([a-z]+[0-9]*)$/-\1/')
tdir="$HOME/Library/Application Support/Godot/export_templates/$ver"
print "Godot $full"
if [[ ! -f "$tdir/macos.zip" || ! -f "$tdir/linux_release.x86_64" || ! -f "$tdir/windows_release_x86_64.exe" ]]; then
    print "Downloading Godot $tag export templates (about 1 GB, once)..."
    tmp=$(mktemp -d)
    url="https://github.com/godotengine/godot/releases/download/$tag/Godot_v${tag}_export_templates.tpz"
    curl -L --fail --progress-bar -o "$tmp/templates.tpz" "$url" || \
        curl -L --fail --progress-bar -o "$tmp/templates.tpz" "https://github.com/godotengine/godot-builds/releases/download/$tag/Godot_v${tag}_export_templates.tpz"
    mkdir -p "$tdir"
    unzip -o -j "$tmp/templates.tpz" "templates/macos.zip" "templates/version.txt" \
        "templates/linux_release.x86_64" "templates/linux_debug.x86_64" \
        "templates/windows_release_x86_64.exe" "templates/windows_debug_x86_64.exe" -d "$tdir"
    chmod +x "$tdir"/linux_*.x86_64
    rm -rf "$tmp"
fi
mkdir -p Builds/linux Builds/windows
print "Importing assets..."
"$engine" --headless --path "$game" --import

print "Exporting the Mac app..."
app="$PWD/Builds/veloctave.app"
"$engine" --headless --path "$game" --export-release "macOS" "$app"
codesign --verify --deep --strict "$app" && print "Signature OK (ad-hoc, not notarised)"
appver=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$app/Contents/Info.plist")

print "Exporting Linux..."
"$engine" --headless --path "$game" --export-release "Linux" "$PWD/Builds/linux/veloctave.x86_64"
chmod +x "$PWD/Builds/linux/veloctave.x86_64"

print "Exporting Windows..."
"$engine" --headless --path "$game" --export-release "Windows" "$PWD/Builds/windows/veloctave.exe"

# Zips for a GitHub release. ditto keeps the Mac app's signature and attributes intact;
# zip keeps the Linux binary's executable bit.
print "Packing release zips..."
rm -f Builds/veloctave-*.zip
ditto -c -k --sequesterRsrc --keepParent "$app" "Builds/veloctave-$appver-macos-apple-silicon.zip"
(cd Builds/linux && zip -q -X "../veloctave-$appver-linux-x86_64.zip" veloctave.x86_64)
(cd Builds/windows && zip -q -X "../veloctave-$appver-windows-x86_64.zip" veloctave.exe)
ls -lh Builds/*.zip
print "Done."
open "$PWD/Builds"
