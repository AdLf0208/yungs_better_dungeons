#!/usr/bin/env bash
# Fail-capable in-game leg for slice 4: `spider_dungeon` place, assembled by this
# port's third own StructureType (`betterdungeons:spider_dungeon`, registered
# through `register_structure_type`), whose pieces are procedural.
#
#   ports/tools/gh-slice.sh prepare (hosted) betterdungeons
#   eval "$(ports/tools/hosted workflow env (gh-slice.sh) betterdungeons)"
#   ports/tools/build-slot.sh e2e --job e2e-betterdungeons-spider \
#       --port ports/betterdungeons -- tools/e2e-spider.sh
#
# Assertions:
#  A. `/place structure betterdungeons:spider_dungeon 0 64 0` succeeds in a
#     force-loaded box, and `cobweb` in a 48-block search goes 0 -> >= 10.
#     The 10 is pinned from the jar's piece code, not from this run: the nest
#     surrounds its spawner with a cobweb sphere of radius 3 at chance 0.5
#     into carved air — 93 integer candidate cells, about 37 expected after
#     the wool sphere takes its share — before `decorateCave` adds its 15%
#     rim cobwebs and any egg room in range adds its own r=2 sphere. Ten is
#     far under the first nest alone.
#  B. The nearest cobweb reads back as `minecraft:cobweb` through `ctl block`.
#  C. `/betterdungeons status` names all three registered types.
#  D. The same Nightly without the package answers
#     `There is no structure with type "betterdungeons:spider_dungeon"` and
#     places nothing (0 cobwebs).
#
# Pre-existing cobwebs (a vanilla mineshaft in the search box) are cleared one
# found block at a time before the place, so the 0 baseline is literal.
#
# SELFTEST=structure inverts A (the box must still be empty), which must fail:
# that proves the assertion is alive. Headless: no screenshot oracle is claimed.
#
#   GAME=$CONTROL_GAME tools/e2e-spider.sh   # control leg: must FAIL (EXIT:1)
#   SELFTEST=structure tools/e2e-spider.sh   # inverted assertion: must FAIL (EXIT:1)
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
LEG=${LEG:-spider}
[ "$GAME" = "$CONTROL_GAME" ] && LEG=${LEG_OVERRIDE:-spider-control}
SOCK=${SOCK:-${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}/betterdungeons-$LEG.sock}
SITE=0
COBWEB_MIN=10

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

# Remove every cobweb vanilla worldgen already put in the search box, so the
# before-count is a literal 0 and the assertion measures only this place.
clear_cobwebs() {
    local before cleared=0 pos
    before=$(count cobweb)
    echo "pre-existing cobwebs in the search box: $before"
    while [ "$before" -gt 0 ] && [ "$cleared" -lt 400 ]; do
        pos=$(ctl find-block cobweb 48 | jq -r '.nearest[0].pos | join(" ")')
        [ -n "$pos" ] && [ "$pos" != null ] || fail "find-block named no cobweb at count $before"
        ctl command "setblock $pos air" >/dev/null
        cleared=$((cleared + 1))
        before=$(count cobweb)
    done
    echo "cleared $cleared pre-existing cobwebs; cobwebs now: $before"
}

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

ctl open BetterDungeonsSpider 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null

say "A. the start box is loaded and cleared, then /place structure"
ctl tp "$SITE" 64 "$SITE" >/dev/null
ctl wait 40 >/dev/null
ctl command "forceload remove all" >/dev/null
FORCELOAD=$(ctl command "forceload add -64 -64 64 64" | jq -r '.chat | join("\n")')
echo "$FORCELOAD"
echo "$FORCELOAD" | grep -q 'force loaded' || fail "the start box was not force-loaded"
ctl wait 60 >/dev/null
clear_cobwebs
BEFORE=$(count cobweb)
echo "before: cobweb=$BEFORE"
[ "$BEFORE" = 0 ] || fail "cobwebs were left in the search box before the place"

PLACED=$(ctl command "place structure betterdungeons:spider_dungeon $SITE 64 $SITE" | jq -r '.chat | join("\n")')
echo "place reply: $PLACED"
ctl wait 20 >/dev/null

say "B. the spider pieces' own blocks"
COBWEBS=$(count cobweb)
COBBLE=$(count cobblestone)
SPAWNERS=$(count spawner)
WOOL=$(count white_wool)
echo "after: cobweb=$COBWEBS cobblestone=$COBBLE spawners=$SPAWNERS white_wool=$WOOL"

if [ "$SELFTEST" = structure ]; then
    say "selftest: the search box must still be empty (must fail)"
    [ "$COBWEBS" -ge "$COBWEB_MIN" ] && fail "SELFTEST: the spider dungeon is in the box, so the assertion is alive" || true
    echo "SELFTEST unexpectedly found an empty box"
    exit 0
fi

echo "$PLACED" | grep -q 'Generated structure "betterdungeons:spider_dungeon"' \
    || fail "the engine did not place the spider structure: $PLACED"
[ "$COBWEBS" -ge "$COBWEB_MIN" ] || fail "only $COBWEBS cobwebs: the nest/egg spheres did not place (>= $COBWEB_MIN pinned from the piece code)"

COBWEB_POS=$(ctl find-block cobweb 48 | jq -r '.nearest[0].pos | join(" ")')
echo "the nearest cobweb is at $COBWEB_POS"
READBACK=$(ctl block $COBWEB_POS)
echo "ctl block $COBWEB_POS: $READBACK"
echo "$READBACK" | grep -q 'cobweb' \
    || fail "the signature block at $COBWEB_POS does not read back as cobweb: $READBACK"

say "C. /betterdungeons status"
STATUS=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
echo "$STATUS"
# Here-strings, not echo pipes: under pipefail grep -q exiting at the first
# match SIGPIPEs the echo of the ~500-line readout (slice 8/9 measured).
grep -q 'types: betterdungeons:small_dungeon_type, betterdungeons:small_nether_dungeon, betterdungeons:spider_dungeon' <<<"$STATUS" \
    || fail "the readout does not name all three registered structure types"
grep -q '227 templates, 33 pools, 12 processor lists' <<<"$STATUS" \
    || fail "the readout does not report what the package carries"
grep -q 'last refusal' <<<"$STATUS" \
    && fail "the generator recorded a refusal: $STATUS"

say "D. the same Nightly without the package"
ctl quit >/dev/null 2>&1 || true
sleep 2
rm -f "$SOCK"
SCRATCH2=$(mktemp -d "${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}"/betterdungeons-spider-change.XXXXXX)
export HORIZON_HOME=$SCRATCH2/home HORIZON_LAUNCHER_HOME=$SCRATCH2/launcher
export XDG_DATA_HOME=$SCRATCH2/data XDG_CONFIG_HOME=$SCRATCH2/config
cd "$SCRATCH2"
ctl launch --game "$CONTROL_GAME" --headless --resources "$RES" --no-pause >/dev/null
ctl open BetterDungeonsSpider 20261105 creative >/dev/null
ctl wait-ready 400 >/dev/null
ctl command "gamerule spawn_mobs false" >/dev/null
ctl tp "$SITE" 64 "$SITE" >/dev/null
ctl command "forceload add -64 -64 64 64" >/dev/null
ctl wait 60 >/dev/null
clear_cobwebs
WITHOUT_PLACE=$(ctl command "place structure betterdungeons:spider_dungeon $SITE 64 $SITE" \
    | jq -r '.chat | join("\n")')
echo "place without the package: $WITHOUT_PLACE"
ctl wait 20 >/dev/null
WITHOUT_COBWEBS=$(count cobweb)
echo "without the package: cobweb=$WITHOUT_COBWEBS"
echo "$WITHOUT_PLACE" | grep -q 'There is no structure with type "betterdungeons:spider_dungeon"' \
    || fail "the control game placed the spider structure: $WITHOUT_PLACE"
[ "$WITHOUT_COBWEBS" = 0 ] || fail "the control game has $WITHOUT_COBWEBS cobwebs"
rm -rf "$SCRATCH2" || true

echo "PASS: /place structure betterdungeons:spider_dungeon placed the procedural pieces ($COBWEBS cobwebs, nearest at $COBWEB_POS reads back through ctl block; the nest sphere alone pins >= $COBWEB_MIN from 93 candidates at 0.5); the same Nightly without the package answers 'There is no structure with type \"betterdungeons:spider_dungeon\"' and places nothing"
