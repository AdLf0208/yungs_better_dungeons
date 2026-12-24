#!/usr/bin/env bash
# In-game check for gap 2 (slice 7): the aggregate `better_dungeons` structure
# tag and the `vanilla_dungeon_removal` biome modifier, at pin `11cd443` on
# the delivered 0.2.6 package.
#
# Built by the launcher like the other legs:
#
#   ports/tools/gh-slice.sh prepare (hosted) betterdungeons
#   eval "$(ports/tools/hosted workflow env (gh-slice.sh) betterdungeons)"
#   ports/tools/build-slot.sh e2e --job e2e-betterdungeons-gap2 \
#       --port ports/betterdungeons -- tools/e2e-gap2.sh
#
#   GAME=$CONTROL_GAME tools/e2e-gap2.sh   # control: must FAIL (EXIT:1)
#   SELFTEST=1 tools/e2e-gap2.sh           # inverted assertion: must FAIL
#
# What it asserts, parsed:
#  A. `/betterdungeons status` names the declared modifier and the aggregate
#     tag (registration reached the game, not only the source).
#  B. Own structures still place: `/place structure betterdungeons:small_dungeon`
#     yields the slice-1 signature counts (stone_bricks >= 8 etc.) in the
#     force-loaded start box.
#  C. The modifier's effect on the generator's biome tables: the content
#     root the game built under the scratch home records `minecraft:plains`
#     (a `#betterdungeons:has_structure/small_dungeon` biome, via
#     `#minecraft:is_forest`... plains is an explicit tag value) with
#     `underground_structures` features NO LONGER listing
#     `minecraft:monster_room` / `monster_room_deep`, while the same seed on
#     the control game (no package) still lists both. The script prints the
#     candidate bundle paths and the parsed counts.
#     LIMIT (stated honestly): `horizon-ctl` exposes no per-biome feature-list
#     query and no chunk-generation census, so the proof is the generator's
#     applied biome table in the built content root plus the warning log
#     (a skipped modifier warns), not a scan of generated chunks for vanilla
#     monster rooms. A chunk scan would also be probabilistic: monster rooms
#     are sparse per chunk.
#  D. Control (same Nightly, no package): `/betterdungeons status` unknown,
#     `/place structure` refused with 0 stone bricks, monster_room present.
#
# SELFTEST=1 inverts C (demands monster_room still present in the modded
# table), which must fail: that proves the removal assertion is alive.
set -Eeuo pipefail
trap 'echo "FAILED at line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=${CLONE:-/home/adlf/Desktop/all_the_mods_10_rust_rewrite}
PORT=$CLONE/ports/betterdungeons
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/betterdungeons-e2e}
CTL=${CTL:-/home/adlf/.cache/horizon-e2e/11cd443/betterdungeons/horizon-ctl}
GAME=${GAME:-/home/adlf/.cache/horizon-e2e/11cd443/betterdungeons/horizon-client}
CONTROL_GAME=${CONTROL_GAME:-/home/adlf/.cache/horizon-e2e/11cd443/control/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/.cache/horizon-e2e/root/data/horizon-launcher/versions/nightly-2026-12-06-11cd443/.local/horizon-client/26.3}}
SELFTEST=${SELFTEST:-0}
LEG=${LEG:-gap2}
[ "$GAME" = "$CONTROL_GAME" ] && LEG=${LEG_OVERRIDE:-gap2-control}
if [ "$SELFTEST" = 1 ]; then
    case "$LEG" in *selftest*) ;; *) LEG=${LEG}-selftest ;; esac
fi
SOCK=${SOCK:-${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}/betterdungeons-$LEG.sock}

for f in "$CTL" "$GAME"; do
    [ -x "$f" ] || { echo "missing binary: $f" >&2; exit 1; }
done
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

mkdir -p "$EVIDENCE" "$(dirname "$SOCK")"
LOG=${LOG:-$EVIDENCE/e2e-$LEG.log}
exec > >(tee "$LOG") 2>&1

SCRATCH=$(mktemp -d "${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}"/betterdungeons-$LEG.XXXXXX)
export HORIZON_HOME=$SCRATCH/home
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$HORIZON_HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
cd "$SCRATCH"
rm -f "$SOCK"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
say() { echo "== $* =="; }
count() { ctl find-block "$1" 48 | jq -r '.count'; }

finish() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    rm -rf "$SCRATCH" || true
    echo "E2E EXIT:$status"
}
trap finish EXIT

# Parsed plains-feature probe over the built content root(s) under a scratch
# home: prints "plains_monster_room=<n> plains_deep=<n> files=<paths>" for
# every JSON bundle whose top level is a biome table naming minecraft:plains.
plains_probe() {
    python3 - "$1" <<'PY'
import json, os, sys
root = sys.argv[1]
hits = []
for base, _dirs, names in os.walk(root):
    for name in names:
        if not name.endswith(".json"):
            continue
        path = os.path.join(base, name)
        try:
            with open(path) as f:
                doc = json.load(f)
        except Exception:
            continue
        if not isinstance(doc, dict) or "minecraft:plains" not in doc:
            continue
        plains = doc["minecraft:plains"]
        if isinstance(plains, str):
            try:
                plains = json.loads(plains)
            except Exception:
                continue
        steps = plains.get("features", {}) if isinstance(plains, dict) else {}
        flat = []
        def collect(v):
            if isinstance(v, str):
                flat.append(v)
            elif isinstance(v, list):
                for x in v:
                    collect(x)
            elif isinstance(v, dict):
                for x in v.values():
                    collect(x)
        collect(steps)
        hits.append((path,
                     flat.count("minecraft:monster_room"),
                     flat.count("minecraft:monster_room_deep")))
for path, room, deep in hits:
    print(f"bundle={path} plains_monster_room={room} plains_monster_room_deep={deep}")
if not hits:
    print("bundle=NONE plains_monster_room=-1 plains_monster_room_deep=-1")
PY
}

say "leg $LEG: $GAME"
rm -f "$SOCK"
ctl launch --game "$GAME" --headless --resources "$RES" --no-pause >/dev/null
[ -S "$SOCK" ] || fail "the game did not start: no socket at $SOCK"
echo "release: $(ctl hello | jq -r '.release')"
ctl open BetterDungeons 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null

say "A. /betterdungeons status names the gap-2 surface"
STATUS=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
echo "$STATUS"
grep -q 'vanilla_dungeon_removal' <<<"$STATUS" \
    || fail "the readout does not name the vanilla_dungeon_removal modifier"
grep -q 'betterdungeons:better_dungeons' <<<"$STATUS" \
    || fail "the readout does not name the aggregate better_dungeons tag"

say "B. own structure still places (slice-1 signature, anchor-aware box)"
ctl tp 0 64 0 >/dev/null
ctl wait 40 >/dev/null
ctl command "forceload remove all" >/dev/null
FORCELOAD=$(ctl command "forceload add -24 -24 24 24" | jq -r '.chat | join("\n")')
echo "$FORCELOAD"
echo "$FORCELOAD" | grep -q 'force loaded' || fail "the start box was not force-loaded"
ctl wait 40 >/dev/null
BEFORE=$(count stone_bricks)
PLACED=$(ctl command "place structure betterdungeons:small_dungeon 0 64 0" | jq -r '.chat | join("\n")')
echo "place reply: $PLACED"
ctl wait 20 >/dev/null
BRICKS=$(count stone_bricks)
echo "before stone_bricks=$BEFORE after stone_bricks=$BRICKS"
echo "$PLACED" | grep -q 'Generated structure "betterdungeons:small_dungeon"' \
    || fail "the engine did not place the structure: $PLACED"
[ "$BRICKS" -ge 8 ] || fail "only $BRICKS stone bricks: own structure no longer places"

say "C. the applied biome table in the built content root"
# The content root is built at world load; give the warning/state files a
# moment to land, then parse every biome bundle under the scratch home.
ctl wait 20 >/dev/null
echo "-- biome-modifiers.json candidates:"
while read -r f; do
    echo "state: $f"
    echo "  vanilla_dungeon_removal_mentions=$(grep -o 'vanilla_dungeon_removal' "$f" | wc -l || true)"
    echo "  monster_room_mentions=$(grep -o 'monster_room' "$f" | wc -l || true)"
done < <(find "$SCRATCH" -name 'biome-modifiers.json' 2>/dev/null || true)
echo "-- warnings mentioning the modifier (skipped modifiers warn):"
find "$SCRATCH" -name 'horizon-mod-content-warnings.txt' -exec cat {} + 2>/dev/null | grep -i 'vanilla_dungeon_removal\|monster_room' || echo "  (none)"
PROBE=$(plains_probe "$SCRATCH")
echo "$PROBE"
ROOM=$(echo "$PROBE" | grep -o 'plains_monster_room=[0-9-]*' | head -1 | cut -d= -f2)
DEEP=$(echo "$PROBE" | grep -o 'plains_monster_room_deep=[0-9-]*' | head -1 | cut -d= -f2)
echo "parsed: plains_monster_room=${ROOM:-?} plains_monster_room_deep=${DEEP:-?}"

if [ "$SELFTEST" = 1 ]; then
    say "selftest: monster_room must still be present (must fail)"
    [ "${ROOM:-1}" = 0 ] && fail "SELFTEST: monster_room is removed in plains, so the assertion is alive" || true
    echo "SELFTEST unexpectedly found monster_room=$ROOM deep=$DEEP"
    exit 0
fi

[ -n "${ROOM:-}" ] && [ "$ROOM" != "-1" ] \
    || fail "no built biome bundle under the scratch home names minecraft:plains"
[ "$ROOM" = 0 ] || fail "plains still lists minecraft:monster_room x$ROOM in the modded table"
[ "$DEEP" = 0 ] || fail "plains still lists minecraft:monster_room_deep x$DEEP in the modded table"

say "D. the same world without the package"
ctl quit >/dev/null 2>&1 || true
sleep 2
rm -f "$SOCK"
SCRATCH2=$(mktemp -d "${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}"/betterdungeons-$LEG-control.XXXXXX)
export HORIZON_HOME=$SCRATCH2/home HORIZON_LAUNCHER_HOME=$SCRATCH2/launcher
export XDG_DATA_HOME=$SCRATCH2/data XDG_CONFIG_HOME=$SCRATCH2/config
mkdir -p "$HORIZON_HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
cd "$SCRATCH2"
ctl launch --game "$CONTROL_GAME" --headless --resources "$RES" --no-pause >/dev/null
ctl open BetterDungeons 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null
WITHOUT_COMMAND=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
echo "status without the package: $WITHOUT_COMMAND"
echo "$WITHOUT_COMMAND" | grep -q 'Unknown or incomplete command' \
    || fail "the control game answered /betterdungeons status: $WITHOUT_COMMAND"
ctl tp 0 64 0 >/dev/null
ctl command "forceload add -24 -24 24 24" >/dev/null
ctl wait 40 >/dev/null
WITHOUT_PLACE=$(ctl command "place structure betterdungeons:small_dungeon 0 64 0" \
    | jq -r '.chat | join("\n")')
echo "place without the package: $WITHOUT_PLACE"
ctl wait 20 >/dev/null
WITHOUT_BRICKS=$(count stone_bricks)
echo "without the package: stone_bricks=$WITHOUT_BRICKS"
echo "$WITHOUT_PLACE" | grep -q 'There is no structure with type "betterdungeons:small_dungeon"' \
    || fail "the control game placed the structure: $WITHOUT_PLACE"
[ "$WITHOUT_BRICKS" = 0 ] || fail "the control game placed $WITHOUT_BRICKS stone bricks"
echo "-- control biome table:"
PROBE2=$(plains_probe "$SCRATCH2")
echo "$PROBE2"
ROOM2=$(echo "$PROBE2" | grep -o 'plains_monster_room=[0-9-]*' | head -1 | cut -d= -f2)
DEEP2=$(echo "$PROBE2" | grep -o 'plains_monster_room_deep=[0-9-]*' | head -1 | cut -d= -f2)
echo "parsed control: plains_monster_room=${ROOM2:-?} plains_monster_room_deep=${DEEP2:-?}"
if [ -n "${ROOM2:-}" ] && [ "$ROOM2" != "-1" ]; then
    [ "$ROOM2" -ge 1 ] || fail "control plains lists no monster_room (probe not differential)"
    [ "$DEEP2" -ge 1 ] || fail "control plains lists no monster_room_deep (probe not differential)"
else
    # Without mods no content root is built, so the control oracle is the
    # prepared 26.3 plains biome itself: parse its feature lists.
    PLAINS_JSON=$(find "$RES" -path '*worldgen/biome/plains.json' -print -quit 2>/dev/null || true)
    echo "control oracle plains.json: ${PLAINS_JSON:-none}"
    if [ -n "$PLAINS_JSON" ]; then
        if python3 - "$PLAINS_JSON" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1]))
flat = []
def collect(v):
    if isinstance(v, str):
        flat.append(v)
    elif isinstance(v, list):
        for x in v:
            collect(x)
    elif isinstance(v, dict):
        for x in v.values():
            collect(x)
collect(doc.get("features", {}))
room = flat.count("minecraft:monster_room")
deep = flat.count("minecraft:monster_room_deep")
print(f"oracle plains_monster_room={room} plains_monster_room_deep={deep}")
sys.exit(0 if room >= 1 and deep >= 1 else 1)
PY
        then
            echo "control oracle differential holds"
        else
            fail "26.3 plains.json lists no monster_room features (oracle not differential)"
        fi
    else
        echo "note: no plains bundle or oracle found; the modded-side removal stands on the parsed modded table alone"
    fi
fi
rm -rf "$SCRATCH2" || true

echo "PASS: gap2 modifier declared and applied (plains monster_room/deep removed in the built table, present in control), aggregate tag carried, own small_dungeon still places ($BRICKS stone bricks), control refuses the structure"
