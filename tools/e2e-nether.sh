#!/usr/bin/env bash
# Fail-capable in-game leg for slice 3: `small_nether_dungeon` place, assembled by this
# port's second own StructureType (`betterdungeons:small_nether_dungeon`, registered
# through `register_structure_type`).
#
#   ports/tools/gh-slice.sh prepare (hosted) betterdungeons
#   eval "$(ports/tools/hosted workflow env (gh-slice.sh) betterdungeons)"
#   ports/tools/build-slot.sh run --job e2e-betterdungeons --port ports/betterdungeons \
#       --step e2e -- bash ports/betterdungeons/tools/e2e-nether.sh
#
# Assertions:
#  A. `/place structure betterdungeons:small_nether_dungeon 0 64 0` succeeds in a
#     force-loaded, settled box, and `nether_bricks` in a 48-block search goes 0 -> >= 8.
#  B. The shell's spawner carries one of the nether dungeon's mobs (skeleton,
#     wither skeleton, zombified piglin, blaze); the orange wool lava markers are
#     gone (the lava-block processor ran); a chest, when the drawn props placed
#     one, carries `betterdungeons:small_nether_dungeon/chests/common`.
#  C. `/betterdungeons status` names both registered types.
#  D. The same Nightly without the package answers
#     `There is no structure with type "betterdungeons:small_nether_dungeon"` and
#     places nothing (0 nether bricks).
#
# SELFTEST=structure inverts A (the box must still be empty), which must fail:
# that proves the assertion is alive. Headless: no screenshot oracle is claimed.
#
#   GAME=$CONTROL_GAME tools/e2e-nether.sh   # control leg: must FAIL (EXIT:1)
#   SELFTEST=structure tools/e2e-nether.sh   # inverted assertion: must FAIL (EXIT:1)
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
LEG=${LEG:-nether}
[ "$GAME" = "$CONTROL_GAME" ] && LEG=${LEG_OVERRIDE:-nether-control}
SOCK=${SOCK:-${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}/betterdungeons-$LEG.sock}
SITE=0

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

ctl open BetterDungeonsNether 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null

say "A. the start box is loaded, then /place structure"
ctl tp "$SITE" 64 "$SITE" >/dev/null
ctl wait 40 >/dev/null
ctl command "forceload remove all" >/dev/null
FORCELOAD=$(ctl command "forceload add -24 -24 24 24" | jq -r '.chat | join("\n")')
echo "$FORCELOAD"
echo "$FORCELOAD" | grep -q 'force loaded' || fail "the start box was not force-loaded"
ctl wait 40 >/dev/null
BEFORE_BRICKS=$(count nether_bricks)
echo "before: nether_bricks=$BEFORE_BRICKS"
[ "$BEFORE_BRICKS" = 0 ] || fail "nether bricks were already in the search box before the place"

PLACED=$(ctl command "place structure betterdungeons:small_nether_dungeon $SITE 64 $SITE" | jq -r '.chat | join("\n")')
echo "place reply: $PLACED"
ctl wait 20 >/dev/null

say "B. the nether shell's own blocks"
BRICKS=$(count nether_bricks)
STAIRS=$(count nether_brick_stairs)
SPAWNERS=$(count spawner)
CHESTS=$(count chest)
WOOL=$(count orange_wool)
echo "after: nether_bricks=$BRICKS nether_brick_stairs=$STAIRS spawners=$SPAWNERS chests=$CHESTS orange_wool=$WOOL"

if [ "$SELFTEST" = structure ]; then
    say "selftest: the search box must still be empty (must fail)"
    [ "$BRICKS" -ge 8 ] && fail "SELFTEST: the nether dungeon is in the box, so the assertion is alive" || true
    echo "SELFTEST unexpectedly found an empty box"
    exit 0
fi

echo "$PLACED" | grep -q 'Generated structure "betterdungeons:small_nether_dungeon"' \
    || fail "the engine did not place the nether structure: $PLACED"
[ "$BRICKS" -ge 8 ] || fail "only $BRICKS nether bricks: the shell did not place"
[ "$STAIRS" -ge 1 ] || fail "no nether brick stairs: the shell did not place"
[ "$SPAWNERS" -ge 1 ] || fail "no mob spawner: the spawner processor did not run"
[ "$WOOL" = 0 ] || fail "$WOOL orange wool left: the lava-block processor did not run"

SPAWNER_POS=$(ctl find-block spawner 48 | jq -r '.nearest[0].pos | join(" ")')
echo "the spawner is at $SPAWNER_POS"
SPAWNER_DATA=$(ctl command "data get block $SPAWNER_POS SpawnData" | jq -r '.chat | join("\n")')
echo "spawner entity: $SPAWNER_DATA"
echo "$SPAWNER_DATA" | grep -qE 'id: "minecraft:(skeleton|wither_skeleton|zombified_piglin|blaze)"' \
    || fail "the spawner carries no nether dungeon mob: $SPAWNER_DATA"

if [ "$CHESTS" -ge 1 ]; then
    CHEST_POS=$(ctl find-block chest 48 | jq -r '.nearest[0].pos | join(" ")')
    CHEST_DATA=$(ctl command "data get block $CHEST_POS LootTable" | jq -r '.chat | join("\n")')
    echo "chest loot: $CHEST_DATA"
    echo "$CHEST_DATA" | grep -q 'betterdungeons:small_nether_dungeon/chests/common' \
        || fail "the chest carries no nether loot table: $CHEST_DATA"
else
    echo "no chest in this draw (the prop pools placed none); loot table unasserted in game"
fi

say "C. /betterdungeons status"
STATUS=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
echo "$STATUS"
# Here-strings, not echo pipes: under pipefail grep -q exiting at the first
# match SIGPIPEs the echo of the ~500-line readout (slice 8/9 measured).
grep -q 'types: betterdungeons:small_dungeon_type, betterdungeons:small_nether_dungeon' <<<"$STATUS" \
    || fail "the readout does not name both registered structure types"
grep -q '227 templates, 33 pools, 12 processor lists' <<<"$STATUS" \
    || fail "the readout does not report what the package carries"
grep -q 'last refusal' <<<"$STATUS" \
    && fail "the generator recorded a refusal: $STATUS"

say "D. the same Nightly without the package"
ctl quit >/dev/null 2>&1 || true
sleep 2
rm -f "$SOCK"
SCRATCH2=$(mktemp -d "${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}"/betterdungeons-nether-change.XXXXXX)
export HORIZON_HOME=$SCRATCH2/home HORIZON_LAUNCHER_HOME=$SCRATCH2/launcher
export XDG_DATA_HOME=$SCRATCH2/data XDG_CONFIG_HOME=$SCRATCH2/config
mkdir -p "$HORIZON_HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
cd "$SCRATCH2"
ctl launch --game "$CONTROL_GAME" --headless --resources "$RES" --no-pause >/dev/null
ctl open BetterDungeonsNether 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null
ctl tp "$SITE" 64 "$SITE" >/dev/null
ctl command "forceload add -24 -24 24 24" >/dev/null
ctl wait 40 >/dev/null
WITHOUT_PLACE=$(ctl command "place structure betterdungeons:small_nether_dungeon $SITE 64 $SITE" \
    | jq -r '.chat | join("\n")')
echo "place without the package: $WITHOUT_PLACE"
ctl wait 20 >/dev/null
WITHOUT_BRICKS=$(count nether_bricks)
echo "without the package: nether_bricks=$WITHOUT_BRICKS"
echo "$WITHOUT_PLACE" | grep -q 'There is no structure with type "betterdungeons:small_nether_dungeon"' \
    || fail "the control game placed the nether structure: $WITHOUT_PLACE"
[ "$WITHOUT_BRICKS" = 0 ] || fail "the control game placed $WITHOUT_BRICKS nether bricks"
rm -rf "$SCRATCH2" || true

echo "PASS: /place structure betterdungeons:small_nether_dungeon placed the shell ($BRICKS nether bricks, $STAIRS nether brick stairs, $SPAWNERS spawner carrying a nether dungeon mob, orange wool markers processed to lava); the same Nightly without the package answers 'There is no structure with type \"betterdungeons:small_nether_dungeon\"' and places nothing"
