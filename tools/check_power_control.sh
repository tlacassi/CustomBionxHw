#!/bin/sh
# Contrôle la carte Power Control sur une copie temporaire : ERC, DRC (avec et sans recalcul des zones), parité.
# Code de sortie 0 seulement si tout est à zéro. Ne modifie pas le projet.
set -eu
CLI=${KICAD_CLI:-$(command -v kicad-cli || echo /Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli)}
[ -x "$CLI" ] || { echo "kicad-cli introuvable (définir KICAD_CLI)" >&2; exit 2; }
SRC=$(cd "$(dirname "$0")/../pcb_power_control" && pwd)
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
rsync -a --exclude .history --exclude '~*' "$SRC/" "$TMP/pcb/"
N="$TMP/pcb/BionX_Power_Control"
"$CLI" sch erc --severity-all --format json -o "$TMP/erc.json" "$N.kicad_sch" >"$TMP/log" 2>&1 || { cat "$TMP/log" >&2; exit 2; }
"$CLI" pcb drc --severity-all --schematic-parity --format json -o "$TMP/drc.json" "$N.kicad_pcb" >"$TMP/log" 2>&1 || { cat "$TMP/log" >&2; exit 2; }
"$CLI" pcb drc --severity-all --schematic-parity --refill-zones --format json -o "$TMP/drc_zones.json" "$N.kicad_pcb" >"$TMP/log" 2>&1 || { cat "$TMP/log" >&2; exit 2; }
python3 -I - "$TMP" <<'P'
import json, sys
d = sys.argv[1]; bad = 0
def show(name, items):
    global bad
    print(f"{name:42} {len(items)}"); bad += len(items)
    for v in items[:20]:
        print("   ", v["type"], "|", " / ".join(i["description"] for i in v["items"]))
e = json.load(open(d + "/erc.json"))
show("ERC", [v for s in e["sheets"] for v in s["violations"]])
for f, t in (("drc", "zones enregistrées"), ("drc_zones", "zones recalculées")):
    j = json.load(open(f"{d}/{f}.json"))
    show(f"DRC, {t}", j["violations"])
    show(f"Non connectés, {t}", j["unconnected_items"])
    show(f"Parité schéma/PCB, {t}", j["schematic_parity"])
print("OK" if not bad else "ÉCHEC"); sys.exit(bool(bad))
P
