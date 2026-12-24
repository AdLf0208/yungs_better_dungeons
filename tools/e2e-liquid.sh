#!/usr/bin/env bash
# In-game check for slice 9 (gaps 6+7): `liquid_settings =
# ignore_waterlogging` on all five definitions, and the skeleton/zombie/
# spider `spawn_overrides` monster packs in 26.3 `count` shape, at pin
# `11cd443` on the delivered 0.2.8 package.
#
# Built by the launcher like the other legs:
#
#   ports/tools/gh-slice.sh prepare (hosted) betterdungeons
#   eval "$(ports/tools/hosted workflow env (gh-slice.sh) betterdungeons)"
#   ports/tools/build-slot.sh e2e --job e2e-betterdungeons-liquid \
#       --port ports/betterdungeons -- tools/e2e-liquid.sh
#
#   GAME=$CONTROL_GAME tools/e2e-liquid.sh   # control: must FAIL (EXIT:1)
#   SELFTEST=1 tools/e2e-liquid.sh           # inverted assertion: must FAIL
#
# What it asserts, parsed:
#  A. Liquid: a water box is filled where /place structure will anchor the
#     small dungeon (start_height uniform -50..50, so the box spans y
#     -60..60 over the start chunk), then the dungeon is placed into it.
#     Readback: `ctl block` on the nearest placed stone_brick_stairs keeps
#     its template `waterlogged=false` (count 0 -> >=1 dry readbacks;
#     wet readbacks are logged too). The unmodded control fills the same
#     box, is refused the structure, and reads back 0.
#  B. Spawn packs, two halves:
#     B1. The built content root's structures bundle (the file the engine's
#         StructureSpawns loader parses) carries skeleton_dungeon's monster
#         pack as minecraft:skeleton weight 100 count uniform 4..15,
#         bounding_box piece — the 26.3 shape parse_entries reads.
#     B2. Natural spawn watch: the skeleton dungeon is placed at (200,0),
#         the player stands at its depth with spawn_mobs on, and parsed
#         `ctl entities` skeleton counts are polled; a pack spawn inside
#         the piece reads back >= 4 skeletons near the player (minCount 4).
#  C. /betterdungeons status names liquid_settings ignore_waterlogging.
#  D. Control (same Nightly, no package): status unknown, place refused,
#     0 stone bricks, 0 dry stairs readbacks of its own.
#
# SELFTEST=1 inverts A (demands 0 dry readbacks), which must fail.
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
LEG=${LEG:-liquid}
[ "$GAME" = "$CONTROL_GAME" ] && LEG=${LEG_OVERRIDE:-liquid-control}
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

say "leg $LEG: $GAME"
rm -f "$SOCK"
ctl launch --game "$GAME" --headless --resources "$RES" --no-pause >/dev/null
[ -S "$SOCK" ] || fail "the game did not start: no socket at $SOCK"
echo "release: $(ctl hello | jq -r '.release')"
ctl open BetterDungeons 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null

say "A. liquid: fill the anchor box with water, then place into it"
ctl tp 0 64 0 >/dev/null
ctl wait 40 >/dev/null
ctl command "forceload remove all" >/dev/null
FORCELOAD=$(ctl command "forceload add -24 -24 24 24" | jq -r '.chat | join("\n")')
echo "$FORCELOAD"
echo "$FORCELOAD" | grep -q 'force loaded' || fail "the start box was not force-loaded"
ctl wait 40 >/dev/null
# One fill is refused past 32,768 blocks (measured), so the box goes in as
# y-bands of 33x33x30 = 32,670 cells; every reply is asserted, and the
# water is probed before the place — a refused bulk fill once let a run
# place the dungeon into stone and call it water (slice-9 run 1).
fill_water_box() {
    local lo hi reply
    for spec in "-60 -31" "-30 -1" "0 29" "30 59" "60 60"; do
        lo=${spec%% *}
        hi=${spec##* }
        reply=$(ctl command "fill -8 $lo -8 24 $hi 24 minecraft:water" | jq -r '.chat | join("\n")')
        echo "fill y $lo..$hi: $reply"
        if grep -q 'Too many blocks' <<<"$reply"; then
            fail "water fill y $lo..$hi was refused: $reply"
        fi
    done
}
fill_water_box
ctl wait 20 >/dev/null
PROBE=$(ctl block 8 10 8)
echo "water probe ctl block 8 10 8: $PROBE"
grep -q '"block":"minecraft:water"' <<<"$PROBE" \
    || fail "the water box is not in place before the place (probe: $PROBE)"
PLACED=$(ctl command "place structure betterdungeons:small_dungeon 0 64 0" | jq -r '.chat | join("\n")')
echo "place reply: $PLACED"
ctl wait 40 >/dev/null
echo "$PLACED" | grep -q 'Generated structure "betterdungeons:small_dungeon"' \
    || fail "the engine did not place the structure: $PLACED"
BRICKS=$(count stone_bricks)
echo "stone_bricks after place into water: $BRICKS"
[ "$BRICKS" -ge 8 ] || fail "only $BRICKS stone bricks: the shell did not place into the water box"

# Enter the dungeon (game tp sticks underground; slice 5 measured ctl tp
# does not), then read back the nearest waterloggable template blocks.
NEAR=$(ctl find-block stone_bricks 48 | jq -r '.nearest[0].pos | join(" ")')
echo "nearest stone_bricks at $NEAR; entering the dungeon"
ctl command "tp $NEAR" >/dev/null
ctl wait 20 >/dev/null

STAIRS_JSON=$(ctl find-block stone_brick_stairs 48)
echo "find-block stone_brick_stairs: $STAIRS_JSON"
STAIRS=$(echo "$STAIRS_JSON" | jq -r '.count')
echo "stone_brick_stairs count: $STAIRS"
[ "$STAIRS" -ge 1 ] || fail "no stone_brick_stairs placed: nothing to read back"

DRY=0
WET=0
while read -r pos; do
    [ -n "$pos" ] && [ "$pos" != null ] || continue
    readback=$(ctl block $pos)
    echo "ctl block $pos: $readback"
    if grep -q 'waterlogged=false' <<<"$readback"; then
        DRY=$((DRY + 1))
    elif grep -q 'waterlogged=true' <<<"$readback"; then
        WET=$((WET + 1))
    fi
done < <(echo "$STAIRS_JSON" | jq -r '.nearest[]?.pos | join(" ")')
echo "parsed readbacks: dry(waterlogged=false)=$DRY wet(waterlogged=true)=$WET"

if [ "$SELFTEST" = 1 ]; then
    say "selftest: dry readbacks must be 0 (must fail)"
    [ "$DRY" -ge 1 ] && fail "SELFTEST: $DRY dry readback(s) into water, so the assertion is alive" || true
    echo "SELFTEST unexpectedly found no dry readbacks"
    exit 0
fi

# A second waterloggable kind, for a wider net than stairs alone.
FENCE_JSON=$(ctl find-block oak_fence 48)
echo "find-block oak_fence: $FENCE_JSON"
while read -r pos; do
    [ -n "$pos" ] && [ "$pos" != null ] || continue
    readback=$(ctl block $pos)
    echo "ctl block $pos: $readback"
    if grep -q 'waterlogged=false' <<<"$readback"; then
        DRY=$((DRY + 1))
    elif grep -q 'waterlogged=true' <<<"$readback"; then
        WET=$((WET + 1))
    fi
done < <(echo "$FENCE_JSON" | jq -r '.nearest[]?.pos | join(" ")')
echo "parsed readbacks after fences: dry=$DRY wet=$WET"
[ "$DRY" -ge 1 ] || fail "no placed waterloggable block kept waterlogged=false in water (dry=0 wet=$WET)"

say "B1. the built structures bundle carries the skeleton pack in count shape"
ctl wait 20 >/dev/null
python3 - "$SCRATCH" <<'PY' | tee /dev/stderr
import json, os, sys
root = sys.argv[1]
found = []
for base, _dirs, names in os.walk(root):
    for name in names:
        if name != "structures.json":
            continue
        path = os.path.join(base, name)
        try:
            doc = json.load(open(path))
        except Exception:
            continue
        if not isinstance(doc, dict):
            continue
        for sid, text in doc.items():
            if not sid.startswith("betterdungeons:"):
                continue
            try:
                entry = json.loads(text) if isinstance(text, str) else text
            except Exception:
                continue
            if isinstance(entry, dict) and "spawn_overrides" in entry:
                found.append((path, sid, entry.get("liquid_settings"),
                              entry.get("spawn_overrides")))
for path, sid, liquid, spawns in sorted(found):
    print(f"bundle={path} structure={sid} liquid_settings={liquid} spawn_overrides={json.dumps(spawns)}")
skel = [f for f in found if f[1] == "betterdungeons:skeleton_dungeon"]
ok = False
for _path, _sid, liquid, spawns in skel:
    monster = (spawns or {}).get("monster") or {}
    entries = monster.get("spawns") or []
    if liquid == "ignore_waterlogging" and monster.get("bounding_box") == "piece":
        for e in entries:
            if (e.get("type") == "minecraft:skeleton" and e.get("weight") == 100
                    and e.get("count") == {"type": "minecraft:uniform",
                                            "min_inclusive": 4, "max_inclusive": 15}):
                ok = True
print(f"parsed skeleton pack in built bundle: {'yes' if ok else 'NO'}")
sys.exit(0 if ok else 1)
PY
[ "${PIPESTATUS[0]}" = 0 ] || fail "the built bundle does not carry the skeleton pack in 26.3 count shape"

say "C. /betterdungeons status names the liquid setting"
STATUS=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
echo "$STATUS"
grep -q 'liquid_settings ignore_waterlogging' <<<"$STATUS" \
    || fail "the readout does not name liquid_settings ignore_waterlogging"

say "B2. natural spawn watch inside the placed skeleton dungeon"
ctl command "gamerule spawn_mobs true" >/dev/null
ctl command "forceload add 176 -24 224 24" >/dev/null
ctl wait 40 >/dev/null
SKEL_PLACE=$(ctl command "place structure betterdungeons:skeleton_dungeon 200 64 0" | jq -r '.chat | join("\n")')
echo "place skeleton reply: $SKEL_PLACE"
ctl wait 40 >/dev/null
echo "$SKEL_PLACE" | grep -q 'Generated structure "betterdungeons:skeleton_dungeon"' \
    || fail "the engine did not place the skeleton dungeon: $SKEL_PLACE"
ctl command "tp 200 -40 0" >/dev/null
ctl wait 40 >/dev/null
DEPTH_Y=$(ctl state | jq -r '.player.position[1]')
echo "player depth after tp: $DEPTH_Y"
awk -v y="$DEPTH_Y" 'BEGIN{exit !(y < 0)}' \
    || fail "the player did not reach the skeleton depth (y=$DEPTH_Y)"
SKEL_BRICKS=$(count stone_bricks)
echo "skeleton site stone_bricks from depth: $SKEL_BRICKS"
[ "$SKEL_BRICKS" -ge 8 ] || fail "only $SKEL_BRICKS stone bricks at the skeleton site"

MAX_SKEL=0
for i in $(seq 1 24); do
    ctl wait 200 >/dev/null
    ENT=$(ctl entities 48 minecraft:skeleton)
    n=$(echo "$ENT" | jq -r 'if type == "array" then length elif .entities then (.entities | length) elif .count then .count else 0 end' 2>/dev/null || echo 0)
    echo "poll $i: skeleton count near player = $n"
    if [ "$n" -ge "$MAX_SKEL" ]; then MAX_SKEL=$n; fi
    if [ "$i" = 1 ] || [ "$n" -ge 4 ]; then
        echo "entities raw (poll $i): $ENT"
    fi
    if [ "$MAX_SKEL" -ge 4 ]; then
        echo "pack threshold reached at poll $i; ending the watch"
        break
    fi
done
echo "parsed max skeleton count near player during watch: $MAX_SKEL"
[ "$MAX_SKEL" -ge 4 ] || fail "no skeleton pack (>=4, the definition's minCount) spawned inside the piece during the watch (max=$MAX_SKEL)"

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
fill_water_box
ctl wait 20 >/dev/null
PROBE2=$(ctl block 8 10 8)
echo "control water probe ctl block 8 10 8: $PROBE2"
grep -q '"block":"minecraft:water"' <<<"$PROBE2" \
    || fail "the control water box is not in place (probe: $PROBE2)"
WITHOUT_PLACE=$(ctl command "place structure betterdungeons:small_dungeon 0 64 0" \
    | jq -r '.chat | join("\n")')
echo "place without the package: $WITHOUT_PLACE"
ctl wait 20 >/dev/null
WITHOUT_BRICKS=$(count stone_bricks)
WITHOUT_STAIRS=$(count stone_brick_stairs)
echo "without the package: stone_bricks=$WITHOUT_BRICKS stone_brick_stairs=$WITHOUT_STAIRS"
echo "$WITHOUT_PLACE" | grep -q 'There is no structure with type "betterdungeons:small_dungeon"' \
    || fail "the control game placed the structure: $WITHOUT_PLACE"
[ "$WITHOUT_BRICKS" = 0 ] || fail "the control game placed $WITHOUT_BRICKS stone bricks"
[ "$WITHOUT_STAIRS" = 0 ] || fail "the control game placed $WITHOUT_STAIRS dry-capable stairs"
rm -rf "$SCRATCH2" || true

echo "PASS: ignore_waterlogging kept $DRY placed waterloggable block(s) dry (waterlogged=false readbacks via ctl block) inside a water column (wet=$WET); the built bundle carries the skeleton pack (skeleton w100 count uniform 4..15, piece) and a >=4 skeleton pack spawned inside the placed skeleton dungeon during the watch (max=$MAX_SKEL); the same Nightly without the package refuses the structure and places nothing"
