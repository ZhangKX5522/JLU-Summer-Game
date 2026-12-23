#!/bin/bash
# Build either from installed Godot templates, or the local release templates.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build/Windows qa
G="${G:-/Applications/Godot.app/Contents/MacOS/Godot}"
presets=game/export_presets.cfg
cp "$presets" qa/presets.saved
restore_presets() { cp qa/presets.saved "$presets"; }
trap restore_presets EXIT
python3 - <<'PY'
import pathlib,re
p=pathlib.Path('game/export_presets.cfg')
text=p.read_text()
# Mark the distributed data as public even under a debug host. The
# original presets are restored on exit for ordinary editor/debug use.
def mark_public(match):
    tags=[tag for tag in match[1].split(',') if tag]
    if 'campus_public' not in tags:tags.append('campus_public')
    return 'custom_features="'+','.join(tags)+'"'
text=re.sub(r'^custom_features="([^"]*)"',mark_public,text,flags=re.MULTILINE)
parts=text.split('[preset.1]')
for idx,path in enumerate([pathlib.Path('tools/macos.zip'),pathlib.Path('tools/windows_release_x86_64.exe')]):
 if path.is_file():parts[idx]=re.sub(r'custom_template/(debug|release)=".*?"',lambda m:'custom_template/'+m[1]+'="'+str(path.resolve())+'"',parts[idx])
p.write_text('[preset.1]'.join(parts))
PY
"$G" --headless --path game --import >qa/export_import.log 2>&1
"$G" --headless --path game --export-release "macOS" "$PWD/build/JLU.app" >qa/export_mac.log 2>&1
"$G" --headless --path game --export-release "Windows Desktop" "$PWD/build/Windows/JLU.exe" >qa/export_win.log 2>&1
codesign --verify --deep --strict build/JLU.app
"$G" --headless --main-pack "$PWD/build/Windows/JLU.pck" --quit-after 36 -- --check >qa/windowscheck.log 2>&1
echo "Builds: build/JLU.app, build/Windows"
