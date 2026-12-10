#!/usr/bin/env bash
# Fail-capable in-game leg for the two data-route structures carried by slice 2:
# `betterdungeons:skeleton_dungeon` and `betterdungeons:zombie_dungeon`.
#
# Both definitions ship on `yungsapi:yung_jigsaw`, a type the pin's engine reads
# from data (0b14f8a `start.rs:372` -> `jigsaw::Draws::Yung`). The Java processors
# were dropped from the carried lists (the engine refuses an unknown
# `processor_type` at `processor.rs:876`), but the vanilla `minecraft:rule`
# chains remain, so the weathering and cave-air rules still run.
#
# The package is compiled into the game by the launcher (it is a native mod for
# the small dungeon); the new families are carried in its `data/` directory:
#
#   ports/tools/launcher-game.sh run betterdungeons
#
# exports GAME/CTL/CONTROL_GAME/RES and leases the slot. This script must run
# inside that lease. Evidence goes to ports/_shared/evidence/betterdungeons-e2e/.
#
#   GAME=$CONTROL_GAME tools/e2e-new.sh   # control: must FAIL (EXIT:1)
#   SELFTEST=1 tools/e2e-new.sh           # inverted assertion: must FAIL (EXIT:1)
#
# Every leg ends with `E2E EXIT:<n>` from its trap, which check-e2e-logs.py reads.
set -Eeuo pipefail
trap 'echo "FAILED at line $LINENO: $BASH_COMMAND" >&2' ERR

CLONE=${CLONE:-/home/adlf/Desktop/all_the_mods_10_rust_rewrite}
PORT=$CLONE/ports/betterdungeons
EVIDENCE=${EVIDENCE:-$CLONE/ports/_shared/evidence/betterdungeons-e2e}
CTL=${CTL:-/home/adlf/.cache/horizon-e2e/0b14f8a/betterdungeons/horizon-ctl}
GAME=${GAME:-/home/adlf/.cache/horizon-e2e/0b14f8a/betterdungeons/horizon-client}
CONTROL_GAME=${CONTROL_GAME:-/home/adlf/.cache/horizon-e2e/0b14f8a/control/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/.cache/horizon-e2e/root/data/horizon-launcher/versions/nightly-2026-11-18-0b14f8a/.local/horizon-client/26.3}}
SELFTEST=${SELFTEST:-0}
LEG=${LEG:-new}
[ "$GAME" = "$CONTROL_GAME" ] && LEG=${LEG_OVERRIDE:-new-control}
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
ctl launch --game "$GAME" --headless --resources "$RES" --no-pause >/dev/null
[ -S "$SOCK" ] || fail "the game did not start: no socket at $SOCK"
echo "release: $(ctl hello | jq -r '.release')"
ctl open BetterDungeonsNew 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null

# Place each structure in a force-loaded, settled box and count its own blocks.
probe() { # <x> <z> <structure>
    local x=$1 z=$2 structure=$3 reply bricks mossy air spawners chests
    ctl tp "$x" 64 "$z" >/dev/null
    ctl wait 40 >/dev/null
    ctl command "forceload remove all" >/dev/null
    local loaded
    loaded=$(ctl command "forceload add $((x-24)) $((z-24)) $((x+24)) $((z+24))" \
             | jq -r '.chat | join("\n")')
    echo "$loaded" | grep -q 'force loaded' || fail "the start box was not force-loaded"
    ctl wait 40 >/dev/null
    local before
    before=$(count stone_bricks)
    [ "$before" = 0 ] || fail "stone bricks were already in the box before the place"
    reply=$(ctl command "place structure $structure $x 64 $z" | jq -r '.chat | join("\n")')
    echo "place $structure reply: $reply"
    ctl wait 20 >/dev/null
    bricks=$(count stone_bricks)
    mossy=$(count mossy_stone_bricks)
    air=$(count cave_air)
    spawners=$(count spawner)
    chests=$(count chest)
    echo "after $structure: stone_bricks=$bricks mossy_stone_bricks=$mossy cave_air=$air spawners=$spawners chests=$chests"

    if [ "$SELFTEST" = 1 ]; then
        [ "$bricks" -ge 8 ] && fail "SELFTEST: $structure is in the box, so the assertion is alive" || true
        return 0
    fi
    echo "$reply" | grep -q "Generated structure \"$structure\"" \
        || fail "the engine did not place $structure: $reply"
    [ "$bricks" -ge 8 ] || fail "only $bricks stone bricks from $structure: the shell did not place"
    [ "$mossy" -ge 1 ] || fail "no mossy stone bricks: the carried rule processor did not run"
    [ "$air" -ge 8 ] || fail "no cave air: the carried rule processor did not run"
    [ "$spawners" -ge 1 ] || fail "no spawner: the templates did not place their block entities"
    [ "$chests" -ge 1 ] || fail "no chest: the templates did not place their loot containers"
}

say "A. the skeleton dungeon (start pool skeleton_dungeon, 59 templates)"
probe 0 0 betterdungeons:skeleton_dungeon
say "B. the zombie dungeon (start pool zombie_dungeon, 69 templates)"
probe 200 0 betterdungeons:zombie_dungeon

say "C. the same Nightly without the package"
ctl quit >/dev/null 2>&1 || true
sleep 2
rm -f "$SOCK"
SCRATCH2=$(mktemp -d "${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}"/betterdungeons-new-change.XXXXXX)
export HORIZON_HOME=$SCRATCH2/home HORIZON_LAUNCHER_HOME=$SCRATCH2/launcher
export XDG_DATA_HOME=$SCRATCH2/data XDG_CONFIG_HOME=$SCRATCH2/config
mkdir -p "$HORIZON_HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
cd "$SCRATCH2"
ctl launch --game "$CONTROL_GAME" --headless --resources "$RES" --no-pause >/dev/null
ctl open BetterDungeonsNew 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null
ctl tp 0 64 0 >/dev/null
ctl command "forceload add -24 -24 24 24" >/dev/null
ctl wait 40 >/dev/null
WITHOUT=$(ctl command "place structure betterdungeons:skeleton_dungeon 0 64 0" \
    | jq -r '.chat | join("\n")')
echo "place without the package: $WITHOUT"
ctl wait 20 >/dev/null
WITHOUT_BRICKS=$(count stone_bricks)
echo "without the package: stone_bricks=$WITHOUT_BRICKS"
echo "$WITHOUT" | grep -q 'There is no structure with type "betterdungeons:skeleton_dungeon"' \
    || fail "the control game placed the skeleton dungeon: $WITHOUT"
[ "$WITHOUT_BRICKS" = 0 ] || fail "the control game placed $WITHOUT_BRICKS stone bricks"
rm -rf "$SCRATCH2" || true

echo "PASS: /place structure betterdungeons:skeleton_dungeon and :zombie_dungeon both place their carried shells (stone bricks, mossy stone bricks, cave air, spawners and chests); the same Nightly without the package answers 'There is no structure with type \"betterdungeons:skeleton_dungeon\"' and places nothing"
