#!/bin/sh
# Fabrique une version jouable, prête à donner : export, licences, archive dans release/.
#   sh tools/release/make_release.sh windows
#   sh tools/release/make_release.sh linux
# Il faut les modèles d'export de Godot (Éditeur → Gérer les modèles d'export), ceux du système visé.
set -e
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-/c/Users/yasmi/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
TARGET="$1"
case "$TARGET" in
	windows) PRESET="Windows"; PROGRAM="MinuitPile.exe"; TEMPLATE="windows_release_x86_64.exe"; README="release/LISEZMOI.txt" ;;
	linux) PRESET="Linux"; PROGRAM="MinuitPile.x86_64"; TEMPLATE="linux_release.x86_64"; README="release/LISEZMOI_linux.txt" ;;
	*) echo "usage : make_release.sh windows|linux"; exit 2 ;;
esac
if [ ! -f "$APPDATA/Godot/export_templates/4.7.2.stable/$TEMPLATE" ]; then
	echo "Il manque le modèle d'export $TEMPLATE : Éditeur Godot → Gérer les modèles d'export."
	exit 1
fi
VERSION=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
OUT="builds/$TARGET"
mkdir -p "$OUT"
rm -f "$OUT/$PROGRAM" "$OUT/MinuitPile.pck"
"$GODOT" --headless --path . --export-release "$PRESET" "$OUT/$PROGRAM"
"$GODOT" --headless --path . -s res://tools/release/write_licenses.gd -- "$PWD/$OUT/LICENCES.txt"
python - "$TARGET" "$VERSION" "$OUT" "$PROGRAM" "$README" <<'PY'
import os, sys, tarfile, zipfile
target, version, out, program, readme = sys.argv[1:]
files = [(f"{out}/{program}", program), (f"{out}/MinuitPile.pck", "MinuitPile.pck"), (f"{out}/LICENCES.txt", "LICENCES.txt"), (readme, "LISEZMOI.txt"), ("assets/CREDITS.csv", "CREDITS.csv")]
for path, _ in files:
    if not os.path.getsize(path):
        sys.exit(f"fichier vide : {path}")
if target == "windows":
    archive = f"release/MinuitPile_windows_{version}.zip"
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as box:
        for path, name in files:
            box.write(path, "MinuitPile/" + name)
else:
    # Un .tar.gz garde le droit d'exécution du programme ; pas un .zip fait sous Windows.
    archive = f"release/MinuitPile_linux_{version}.tar.gz"
    def ready(info):
        info.mode = 0o755 if info.name.endswith(program) else 0o644
        info.uid = info.gid = 0
        info.uname = info.gname = ""
        return info
    with tarfile.open(archive, "w:gz", compresslevel=9) as box:
        for path, name in files:
            box.add(path, "MinuitPile/" + name, filter=ready)
print(f"{archive} : {os.path.getsize(archive) / 1048576:.0f} Mo")
PY
