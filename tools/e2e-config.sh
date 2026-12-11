#!/usr/bin/env bash
# In-game check for the config toggles (slice 8, gap 3): the port registers
# `betterdungeons-server.toml` as a pin `ConfigKind::Server` config; the pin
# reads it before a world opens, and generation reads the parsed settings.
#
#   ports/tools/launcher-game.sh run betterdungeons -- tools/e2e-config.sh
#
# (anything that exports GAME/CTL/CONTROL_GAME/RES and runs this script in a
# build-slot lease). Assertions, all parsed, headless:
#
#  A. Heads OFF: the config file is written into the scratch game's
#     `config/` before launch with `enableHeads = false`.
#     `/betterdungeons status` names `enableHeads=false`; after placing
#     `betterdungeons:small_dungeon` the brick signature proves the dungeon
#     generated, and the skull/head count around the placed dungeon (the
#     player is moved onto the dungeon's own blocks first — anchor-aware,
#     the slice-5 lesson) is 0.
#  B. Default ON: a fresh scratch with no config file. The game writes the
#     default file (asserted on disk, `enableHeads = true`), the readout
#     names `enableHeads=true`, and the same place yields skulls >= 1.
#  C. Control: the same Nightly without the package refuses the command and
#     the structure, and places nothing.
#
# SELFTEST=1 inverts A's skull assertion (it must stay 0; the inverted run
# fails because it is 0), proving the assertion is alive.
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
LEG=${LEG:-config}
SOCK=${SOCK:-${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}/betterdungeons-$LEG.sock}
SITE=0

for f in "$CTL" "$GAME" "$CONTROL_GAME"; do
    [ -x "$f" ] || { echo "missing binary: $f" >&2; exit 1; }
done
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

mkdir -p "$EVIDENCE" "$(dirname "$SOCK")"
LOG=${LOG:-$EVIDENCE/e2e-$LEG.log}
exec > >(tee "$LOG") 2>&1

ctl() { "$CTL" --socket "$SOCK" "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
say() { echo "== $* =="; }
count() { ctl find-block "$1" 48 | jq -r '.count // 0'; }
# Every head-shaped block id the templates can place, counted separately and
# summed. The brief's form (`find-block skull`) is also logged per leg.
skulls() {
    local total=0 id n
    for id in skeleton_skull wither_skeleton_skull zombie_head creeper_head dragon_head piglin_head player_head; do
        n=$(count "$id")
        echo "  skull-count $id=$n" >&2
        total=$((total + n))
    done
    echo "$total"
}

SCRATCH=""
finish() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    [ -n "$SCRATCH" ] && rm -rf "$SCRATCH" || true
    echo "E2E EXIT:$status"
}
trap finish EXIT

new_scratch() {
    SCRATCH=$(mktemp -d "${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}"/betterdungeons-$LEG.XXXXXX)
    export HORIZON_HOME=$SCRATCH/home
    export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
    export XDG_DATA_HOME=$SCRATCH/data
    export XDG_CONFIG_HOME=$SCRATCH/config
    export HORIZON_NO_AUDIO=1
    mkdir -p "$HORIZON_HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"
    cd "$SCRATCH"
}

launch() {
    # $1 = game binary, $2 = world label
    rm -f "$SOCK"
    ctl launch --game "$1" --headless --resources "$RES" --no-pause >/dev/null
    [ -S "$SOCK" ] || fail "the game did not start: no socket at $SOCK"
    echo "release: $(ctl hello | jq -r '.release')"
    ctl open "$2" 20261105 creative >/dev/null
    ctl wait-ready 400 >/dev/null
    ctl command "gamerule spawn_mobs false" >/dev/null
}

stop() {
    ctl quit >/dev/null 2>&1 || true
    sleep 2
    rm -f "$SOCK"
    [ -n "$SCRATCH" ] && rm -rf "$SCRATCH" || true
    SCRATCH=""
}

# Place the small dungeon the slice-1 way (force-loaded start box), then move
# the player onto the dungeon's own blocks so the radius-48 counts are
# anchor-aware (slice 5: counting from the surface misses the shell).
place_and_enter() {
    ctl tp "$SITE" 64 "$SITE" >/dev/null
    ctl wait 40 >/dev/null
    ctl command "forceload remove all" >/dev/null
    local force
    force=$(ctl command "forceload add -24 -24 24 24" | jq -r '.chat | join("\n")')
    echo "$force"
    echo "$force" | grep -q 'force loaded' || fail "the start box was not force-loaded"
    ctl wait 40 >/dev/null
    PLACED=$(ctl command "place structure betterdungeons:small_dungeon $SITE 64 $SITE" | jq -r '.chat | join("\n")')
    echo "place reply: $PLACED"
    ctl wait 20 >/dev/null
    echo "$PLACED" | grep -q 'Generated structure "betterdungeons:small_dungeon"' \
        || fail "the engine did not place the structure: $PLACED"
    BRICKS=$(count stone_bricks)
    echo "stone_bricks after place: $BRICKS"
    [ "$BRICKS" -ge 8 ] || fail "only $BRICKS stone bricks: the shell did not place"
    local near
    near=$(ctl find-block stone_bricks 48 | jq -r '.nearest[0].pos | join(" ")')
    echo "nearest stone_bricks at $near; entering the dungeon"
    # Game tp sticks underground where ctl tp does not (slice 5 measured).
    ctl command "tp $near" >/dev/null
    ctl wait 20 >/dev/null
}

say "A. heads off: config written before launch"
new_scratch
mkdir -p "$SCRATCH/config"
cat > "$SCRATCH/config/betterdungeons-server.toml" <<'EOF'
# YUNG's Better Dungeons settings. Generation reads this file;
# a dungeon already placed keeps whatever it was generated with.
[general]
enableHeads = false
enableNetherBlocks = true
[smallDungeons]
bannerMaxCount = 2
chestMinCount = 1
chestMaxCount = 2
enableOreProps = true
[smallNetherDungeons]
enabled = true
bannerMaxCount = 2
witherSkeletonsDropWitherSkulls = true
blazesDropBlazeRods = true
[zombieDungeons]
zombieDungeonMaxSurfaceStaircaseLength = 20
EOF
echo "pre-written config:"; cat "$SCRATCH/config/betterdungeons-server.toml"
launch "$GAME" BetterDungeons
STATUS_A=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
echo "$STATUS_A"
# Here-strings, not echo pipes: under pipefail grep -q exiting at the first
# match SIGPIPEs the echo of the ~500-line readout (slice 8/9 measured).
grep -q 'enableHeads=false' <<<"$STATUS_A" \
    || fail "the readout does not name enableHeads=false: $STATUS_A"
grep -q 'enableNetherBlocks=true' <<<"$STATUS_A" \
    || fail "the readout does not name the other general toggle: $STATUS_A"
BEFORE_SKULLS=$(skulls)
echo "skulls before place (heads off): $BEFORE_SKULLS"
place_and_enter
echo "find-block skull (brief form): $(count skull)"
AFTER_SKULLS=$(skulls)
echo "skulls after place (heads off): $AFTER_SKULLS stone_bricks=$BRICKS"

if [ "$SELFTEST" = 1 ]; then
    say "selftest: the heads-off count must be 0 (must fail)"
    [ "$AFTER_SKULLS" = 0 ] && fail "SELFTEST: skulls stayed off with heads disabled, so the assertion is alive" || true
    echo "SELFTEST unexpectedly found skulls with heads disabled"
    exit 0
fi

[ "$AFTER_SKULLS" = 0 ] || fail "$AFTER_SKULLS skulls placed with enableHeads=false (stone_bricks=$BRICKS)"
stop

say "B. default on: no config file, the game writes the default"
new_scratch
launch "$GAME" BetterDungeons
CFG="$SCRATCH/config/betterdungeons-server.toml"
[ -f "$CFG" ] || fail "the game did not write the default config at $CFG"
echo "written default config:"; cat "$CFG"
grep -q '^enableHeads = true' "$CFG" || fail "the written default does not enable heads"
STATUS_B=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
echo "$STATUS_B"
grep -q 'enableHeads=true' <<<"$STATUS_B" \
    || fail "the readout does not name enableHeads=true: $STATUS_B"
place_and_enter
echo "find-block skull (brief form): $(count skull)"
B_SKULLS=$(skulls)
echo "skulls after place (default on): $B_SKULLS stone_bricks=$BRICKS"
[ "$B_SKULLS" -ge 1 ] || fail "no skulls with the default config: the heads-off leg would be vacuous"
stop

say "C. control: the same Nightly without the package"
new_scratch
launch "$CONTROL_GAME" BetterDungeons
WITHOUT_COMMAND=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
echo "status without the package: $WITHOUT_COMMAND"
ctl tp "$SITE" 64 "$SITE" >/dev/null
ctl command "forceload add -24 -24 24 24" >/dev/null
ctl wait 40 >/dev/null
WITHOUT_PLACE=$(ctl command "place structure betterdungeons:small_dungeon $SITE 64 $SITE" | jq -r '.chat | join("\n")')
echo "place without the package: $WITHOUT_PLACE"
ctl wait 20 >/dev/null
WITHOUT_BRICKS=$(count stone_bricks)
WITHOUT_SKULLS=$(skulls)
echo "without the package: stone_bricks=$WITHOUT_BRICKS skulls=$WITHOUT_SKULLS"
echo "$WITHOUT_COMMAND" | grep -q 'Unknown or incomplete command' \
    || fail "the control game answered /betterdungeons status: $WITHOUT_COMMAND"
echo "$WITHOUT_PLACE" | grep -q 'There is no structure with type "betterdungeons:small_dungeon"' \
    || fail "the control game placed the structure: $WITHOUT_PLACE"
[ "$WITHOUT_BRICKS" = 0 ] || fail "the control game placed $WITHOUT_BRICKS stone bricks"
[ "$WITHOUT_SKULLS" = 0 ] || fail "the control found $WITHOUT_SKULLS skulls"
stop

echo "PASS: config toggles gate generation — heads off names enableHeads=false and places 0 skulls ($BRICKS stone bricks), default on names enableHeads=true and places $B_SKULLS skulls, the unmodded control refuses the command and the structure"
