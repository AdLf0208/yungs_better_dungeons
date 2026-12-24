#!/usr/bin/env bash
# Fail-capable in-game leg for `betterdungeons:skeleton_dungeon` and
# `betterdungeons:zombie_dungeon`, run at pin `11cd443` on the delivered 0.2.5
# package.
#
# Slice 6 moved both families onto this port's own StructureTypes
# (`betterdungeons:skeleton_dungeon` / `:zombie_dungeon`), cloning slices 1/3:
# the own types assemble the carried templates and run the jar's Java
# processor chains in Rust, the spawner processors included. The template
# spawners' `minecraft:pig` placeholder (measured in slice 5) is therefore
# replaced in game: this leg asserts each structure's nearest spawner
# `SpawnData` names its family mob and no pig survives.
#
# Thresholds are pinned per structure from its single start template in the
# delivered package (evidence/betterdungeons/skeleton-zombie/thresholds.log),
# not copied between structures:
#   skeleton (`skeleton_shell`, the only start-pool element): 436 stone_bricks
#   (rules weather ~50% away, still >>8), 8194 air -> cave_air, 926 cobblestone;
#   spawner/chest arrive via the guaranteed stair1 chain (every stair1
#   template carries a spawner).
#   zombie (`zombie_start`, the only start-pool element): 425 mossy_cobblestone
#   (rules convert 0.35-0.65 of it away, still >>50 new blocks; asserted as a
#   before->after delta because the (200,0) site has 266 natural mossy
#   cobblestone terrain blocks), 295 cobblestone + the
#   conversions, 161 smooth_stone (no rule touches it), 1542 air -> cave_air,
#   and exactly 1 chest + 1 spawner in the start piece itself. The zombie
#   family contains ZERO stone_bricks in all 69 templates, so a skeleton-style
#   stone_bricks assertion would be vacuous-to-false there; mossy_cobblestone
#   is its signature block instead.
#
# The package is compiled into the game by the launcher (it is a native mod for
# the small/nether/spider dungeons); the skeleton/zombie families are carried
# in its `data/` directory:
#
#   ports/tools/gh-slice.sh prepare (hosted) betterdungeons
#   eval "$(ports/tools/hosted workflow env (gh-slice.sh) betterdungeons)"
#   ports/tools/build-slot.sh e2e --job e2e-betterdungeons-new \
#       --port ports/betterdungeons -- tools/e2e-new.sh
# (the launcher build compiles the native package into the game, slices 1/3/4
# and 6 alike; the slot's e2e step rebuilds and runs in one lease)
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
CTL=${CTL:-/home/adlf/.cache/horizon-e2e/11cd443/betterdungeons/horizon-ctl}
GAME=${GAME:-/home/adlf/.cache/horizon-e2e/11cd443/betterdungeons/horizon-client}
CONTROL_GAME=${CONTROL_GAME:-/home/adlf/.cache/horizon-e2e/11cd443/control/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/.cache/horizon-e2e/root/data/horizon-launcher/versions/nightly-2026-12-06-11cd443/.local/horizon-client/26.3}}
SELFTEST=${SELFTEST:-0}
LEG=${LEG:-new}
[ "$GAME" = "$CONTROL_GAME" ] && LEG=${LEG_OVERRIDE:-new-control}
# A selftest run must not overwrite the green leg's log.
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
ctl launch --game "$GAME" --headless --resources "$RES" --no-pause >/dev/null
[ -S "$SOCK" ] || fail "the game did not start: no socket at $SOCK"
echo "release: $(ctl hello | jq -r '.release')"
ctl open BetterDungeonsNew 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null

# Place each structure in a force-loaded, settled box and count its own blocks.
# <sig_block> <sig_min> are that structure's pinned signature (see header):
# skeleton stone_bricks>=8, zombie mossy_cobblestone>=50.
probe() { # <x> <z> <structure> <sig_block> <sig_min>
    local x=$1 z=$2 structure=$3 sig_block=$4 sig_min=$5 reply
    local bricks mossy_bricks mossy_cobble cobble smooth air spawners chests before_sig sig_count
    ctl tp "$x" 64 "$z" >/dev/null
    ctl wait 40 >/dev/null
    ctl command "forceload remove all" >/dev/null
    local loaded
    loaded=$(ctl command "forceload add $((x-24)) $((z-24)) $((x+24)) $((z+24))" \
             | jq -r '.chat | join("\n")')
    echo "$loaded" | grep -q 'force loaded' || fail "the start box was not force-loaded"
    ctl wait 200 >/dev/null
    before_sig=$(count "$sig_block")
    echo "before $structure: $sig_block=$before_sig"
    case "$structure" in
        *skeleton_dungeon)
            [ "$before_sig" = 0 ] || fail "$sig_block was already in the box before the place ($before_sig)"
            ;;
        *zombie_dungeon)
            # The (200,0) surface box has natural mossy cobblestone terrain
            # (measured 266 before the place), so the zombie signature is a
            # before->after delta, not an absolute count. Recorded, not cleared:
            # clearing 266 terrain blocks would rewrite the site under test.
            ;;
    esac
    reply=$(ctl command "place structure $structure $x 64 $z" | jq -r '.chat | join("\n")')
    echo "place $structure reply: $reply"
    ctl wait 20 >/dev/null
    case "$structure" in
        *skeleton_dungeon)
            # The engine places a /place-structure start at its sampled
            # start_height (skeleton uniform absolute -50..-30), not at the
            # /place y, and find-block searches a 3D radius around the player:
            # from y=64 the shell at y~-46 is invisible to it (measured: 0
            # from the surface, 1253 stone bricks from depth). Count from the
            # anchor depth. `ctl tp` does not stick underground (measured:
            # player stays at y=61); the game tp command does.
            # The start box is also settled longer here: chunks must be
            # generated before the place or the write is lost.
            ctl command "tp $x -40 $z" >/dev/null
            ctl wait 40 >/dev/null
            local depth_y
            depth_y=$(ctl state | jq -r '.player.position[1]')
            echo "player depth after tp: $depth_y"
            awk -v y="$depth_y" 'BEGIN{exit !(y < 0)}' \
                || fail "the player did not reach the skeleton depth (y=$depth_y); counts would miss the shell"
            ;;
    esac
    bricks=$(count stone_bricks)
    mossy_bricks=$(count mossy_stone_bricks)
    mossy_cobble=$(count mossy_cobblestone)
    cobble=$(count cobblestone)
    smooth=$(count smooth_stone)
    air=$(count cave_air)
    spawners=$(count spawner)
    chests=$(count chest)
    sig_count=$([ "$sig_block" = stone_bricks ] && echo "$bricks" || echo "$mossy_cobble")
    local sig_delta=$((sig_count - before_sig))
    echo "after $structure: stone_bricks=$bricks mossy_stone_bricks=$mossy_bricks mossy_cobblestone=$mossy_cobble cobblestone=$cobble smooth_stone=$smooth cave_air=$air spawners=$spawners chests=$chests (signature delta $sig_block=$sig_delta)"

    if [ "$SELFTEST" = 1 ]; then
        [ "$sig_delta" -ge "$sig_min" ] && fail "SELFTEST: $structure is in the box ($sig_block delta=$sig_delta), so the assertion is alive" || true
        return 0
    fi
    echo "$reply" | grep -q "Generated structure \"$structure\"" \
        || fail "the engine did not place $structure: $reply"
    [ "$air" -ge 8 ] || fail "no cave air from $structure: the carried rule processor did not run"
    [ "$spawners" -ge 1 ] || fail "no spawner from $structure: the templates did not place their block entities"
    [ "$chests" -ge 1 ] || fail "no chest from $structure: the templates did not place their loot containers"

    local spawner_pos spawner_data chest_pos chest_data fam=${structure##*:}
    spawner_pos=$(ctl find-block spawner 48 | jq -r '.nearest[0].pos | join(" ")')
    spawner_data=$(ctl command "data get block $spawner_pos SpawnData" | jq -r '.chat | join("\n")')
    echo "spawner at $spawner_pos entity: $spawner_data"
    chest_pos=$(ctl find-block chest 48 | jq -r '.nearest[0].pos | join(" ")')
    chest_data=$(ctl command "data get block $chest_pos LootTable" | jq -r '.chat | join("\n")')
    echo "chest loot at $chest_pos: $chest_data"
    echo "$chest_data" | grep -q "betterdungeons:$fam/chests/" \
        || fail "the nearest chest from $structure carries no $fam loot table: $chest_data"
    # Slice 6: the spawner processors ran — the nearest spawner's SpawnData
    # names the family mob, and the template's pig placeholder is gone. (The
    # zombie dungeon also places tombstone sword-skeletons deeper in, but its
    # start piece's spawner is the nearest to the anchor the count starts
    # from, as slice 5 measured at the same coordinates.)
    local expected_mob
    case "$structure" in
        *skeleton_dungeon) expected_mob="minecraft:skeleton" ;;
        *zombie_dungeon) expected_mob="minecraft:zombie" ;;
    esac
    echo "$spawner_data" | grep -q "$expected_mob" \
        || fail "the nearest spawner from $structure does not spawn $expected_mob: $spawner_data"
    if echo "$spawner_data" | grep -q "minecraft:pig"; then
        fail "the nearest spawner from $structure still carries the pig placeholder: $spawner_data"
    fi

    case "$structure" in
        *skeleton_dungeon)
            [ "$bricks" -ge 8 ] || fail "only $bricks stone bricks from $structure: the shell did not place"
            [ "$mossy_bricks" -ge 1 ] || fail "no mossy stone bricks: the carried rule processor did not run"
            ;;
        *zombie_dungeon)
            [ "$sig_delta" -ge 50 ] || fail "only $sig_delta new mossy cobblestone from $structure: the start piece did not place (pinned delta >=50 from 425 in zombie_start, less its rule conversions)"
            [ "$cobble" -ge 50 ] || fail "only $cobble cobblestone from $structure: the start piece did not place (pinned >=50 from 295 in zombie_start)"
            [ "$smooth" -ge 8 ] || fail "only $smooth smooth stone from $structure: the start piece did not place (pinned >=8 from 161 in zombie_start)"
            ;;
        *) fail "unknown probe structure $structure" ;;
    esac
}

say "A. the skeleton dungeon (start pool skeleton_dungeon, 59 templates)"
probe 0 0 betterdungeons:skeleton_dungeon stone_bricks 8
say "B. the zombie dungeon (start pool zombie_dungeon, 69 templates, zero stone_bricks)"
probe 200 0 betterdungeons:zombie_dungeon mossy_cobblestone 50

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
ctl tp 200 64 0 >/dev/null
ctl command "forceload add 176 -24 224 24" >/dev/null
ctl wait 40 >/dev/null
WITHOUT_Z=$(ctl command "place structure betterdungeons:zombie_dungeon 200 64 0" \
    | jq -r '.chat | join("\n")')
echo "place zombie without the package: $WITHOUT_Z"
ctl wait 20 >/dev/null
WITHOUT_MOSSY=$(count mossy_cobblestone)
echo "without the package: mossy_cobblestone=$WITHOUT_MOSSY"
echo "$WITHOUT_Z" | grep -q 'There is no structure with type "betterdungeons:zombie_dungeon"' \
    || fail "the control game placed the zombie dungeon: $WITHOUT_Z"
[ "$WITHOUT_MOSSY" = 0 ] || fail "the control game placed $WITHOUT_MOSSY mossy cobblestone"
rm -rf "$SCRATCH2" || true

echo "PASS: /place structure betterdungeons:skeleton_dungeon (>=8 stone bricks, >=1 mossy stone bricks) and :zombie_dungeon (>=50 mossy cobblestone, >=50 cobblestone, >=8 smooth stone; the zombie family has no stone bricks) both place their carried shells with cave air, chests carrying their family loot tables and spawners whose SpawnData names minecraft:skeleton / minecraft:zombie (no pig placeholder); the same Nightly without the package answers 'There is no structure with type \"betterdungeons:skeleton_dungeon\"' and '\"betterdungeons:zombie_dungeon\"' and places nothing"
