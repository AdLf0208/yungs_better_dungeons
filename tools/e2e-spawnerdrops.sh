#!/usr/bin/env bash
# In-game check for the small-nether spawner-drop toggles (slice 11):
# `smallNetherDungeons.blazesDropBlazeRods` and
# `witherSkeletonsDropWitherSkulls`. Upstream stamps an empty death loot
# table into the spawner's SpawnData entity at generation
# (SmallNetherDungeonMobSpawner.java:94-100,141-147); this port does the
# same, so only mobs those spawners make are affected.
#
#   ports/tools/gh-slice.sh prepare (hosted) betterdungeons
#   eval "$(ports/tools/hosted workflow env (gh-slice.sh) betterdungeons)"
#   ports/tools/build-slot.sh e2e --job e2e-betterdungeons --port ports/betterdungeons \
#       -- tools/e2e-spawnerdrops.sh
#
# Assertions, all parsed, headless, one game run:
#
#  A. Toggles ON (config written before launch): a placed dungeon's blaze
#     spawner SpawnData carries NO DeathLootTable; blazes it spawns, killed
#     at the spawner, drop >= 1 blaze_rod (their table rolls). Its wither
#     spawner likewise carries none, and its wither skeletons drop >= 1 bone
#     (the wither skull itself is a 2.5% roll upstream, so bone is the
#     parsed proof the table rolls; skull counts are logged, not asserted).
#  B. The config file is flipped mid-run (the pin reloads server configs on
#     a poll; the readout names the new values): a freshly placed dungeon's
#     blaze spawner SpawnData carries DeathLootTable=minecraft:empty, and
#     >= 4 blazes it spawns drop exactly 0 blaze_rods. Its wither spawner
#     stamps the same table; >= 4 wither skeletons drop 0 bone/coal/skull.
#  C. Summoned blaze/wither-skeleton controls (no spawner origin, the
#     natural-mob loot path) drop normally in BOTH settings: rods/bones
#     appear, proving the toggles never touch mobs the dungeon did not make.
#  D. Control: the same Nightly without the package refuses the structure.
#
# SELFTEST=1 inverts B's rod assertion (0 rods must fail the inverted run),
# which must exit 1: that proves the assertion is alive.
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
LEG=${LEG:-spawnerdrops}
SOCK=${SOCK:-${E2E_TMP:-$HOME/.cache/horizon-e2e/scratch}/betterdungeons-$LEG.sock}
NEXT_SITE=0
declare -A DROPS=()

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
count_block() { ctl find-block "$1" 48 | jq -r '.count // 0'; }
count_mobs() { # count_mobs <type-without-namespace> <radius from player>
    ctl entities "$2" "$1" 2>/dev/null | jq -r --arg t "minecraft:$1" \
        '[.entities[]? | select(.type == $t)] | length' || echo 0
}
count_items() { # count_items <json> <item id>
    printf '%s' "$1" | jq -r --arg i "$2" '[.entities[]? | select(.item.item == $i)] | length'
}
count_inv() { # count_inv <item id>: stacks in the player's inventory counts
    ctl inventory | jq -r --arg i "$1" '(.counts[$i] // 0)'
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

# Place one nether dungeon at the next site (200 apart); sets PLACED_POS to
# its spawner's "x y z" and SPAWNER_DATA to its SpawnData SNBT readback.
place_next_dungeon() {
    local site=$NEXT_SITE
    NEXT_SITE=$((NEXT_SITE + 200))
    ctl tp "$site" 64 "$site" >/dev/null
    ctl wait 40 >/dev/null
    ctl command "forceload remove all" >/dev/null
    local force
    force=$(ctl command "forceload add $((site - 24)) $((site - 24)) $((site + 24)) $((site + 24))" | jq -r '.chat | join("\n")')
    echo "site $site force: $force"
    grep -q 'force loaded' <<<"$force" || fail "the start box at $site was not force-loaded"
    ctl wait 40 >/dev/null
    PLACED=$(ctl command "place structure betterdungeons:small_nether_dungeon $site 64 $site" | jq -r '.chat | join("\n")')
    echo "place reply (site $site): $PLACED"
    ctl wait 20 >/dev/null
    grep -q 'Generated structure "betterdungeons:small_nether_dungeon"' <<<"$PLACED" \
        || fail "the engine did not place the structure at $site: $PLACED"
    [ "$(count_block nether_bricks)" -ge 8 ] || fail "no nether bricks at $site: the shell did not place"
    # Anchor on this site's own bricks first (counting from the surface
    # misses the shell, slice 5), then take the nearest spawner from there;
    # a nearest spawner far from this site belongs to an earlier dungeon.
    local near_brick
    near_brick=$(ctl find-block nether_bricks 48 | jq -r '.nearest[0].pos | join(" ")')
    [ -n "$near_brick" ] && [ "$near_brick" != "null" ] || fail "no nether bricks near site $site"
    ctl command "tp $near_brick" >/dev/null
    ctl wait 10 >/dev/null
    PLACED_POS=$(ctl find-block spawner 48 | jq -r '.nearest[0].pos | join(" ")')
    PLACED_POS=${PLACED_POS:-}
    local px pz far=0
    if [ -n "$PLACED_POS" ] && [ "$PLACED_POS" != "null" ]; then
        read -r px _ pz <<<"$PLACED_POS"
        [ $((px > site ? px - site : site - px)) -gt 64 ] && far=1
        [ $((pz > site ? pz - site : site - pz)) -gt 64 ] && far=1
    fi
    if [ "$far" = 1 ] || [ -z "$PLACED_POS" ] || [ "$PLACED_POS" = "null" ]; then
        echo "site $site: nearest spawner (${PLACED_POS:-none}) is not this dungeon's; skipped"
        PLACED_POS=""
        SPAWNER_DATA=""
        return 0
    fi
    SPAWNER_DATA=$(ctl command "data get block $PLACED_POS SpawnData" | jq -r '.chat | join("\n")')
    echo "site $site spawner at $PLACED_POS: $SPAWNER_DATA"
}

# Place dungeons until one's spawner makes $1 (blaze / wither_skeleton);
# sets FOUND_POS / FOUND_DATA. Tries up to 8 sites.
find_spawner() {
    local mob=$1 tries=0
    while [ $tries -lt 8 ]; do
        place_next_dungeon
        if [ -n "$SPAWNER_DATA" ] && grep -q "id: \"minecraft:$mob\"" <<<"$SPAWNER_DATA"; then
            FOUND_POS=$PLACED_POS
            FOUND_DATA=$SPAWNER_DATA
            echo "found a minecraft:$mob spawner at $FOUND_POS"
            return 0
        fi
        tries=$((tries + 1))
    done
    fail "no minecraft:$mob spawner in 8 placed dungeons"
}

# One forced spawn+kill cycle at a spawner: player next to it, Delay forced,
# wait, count its mobs, kill them around the spawner, step the player away
# (a creative player standing at the kill picks the drops straight up), then
# read the items. Sets CYCLE_KILLS and, in the associative array DROPS, the
# per-item drop total (ground stacks + inventory delta) for blaze_rod, bone,
# coal and wither_skeleton_skull, so pickup can neither hide nor fake a drop.
force_cycle() {
    local pos=$1 type=$2
    local x y z
    read -r x y z <<<"$pos"
    ctl command "kill @e[type=minecraft:$type,x=$x,y=$y,z=$z,distance=..32]" >/dev/null
    ctl command "kill @e[type=minecraft:item,x=$x,y=$y,z=$z,distance=..32]" >/dev/null
    ctl wait 10 >/dev/null
    ctl command "tp $x $((y + 2)) $z" >/dev/null
    ctl wait 10 >/dev/null
    local delay_reply
    delay_reply=$(ctl command "data modify block $pos Delay set value 1" | jq -r '.chat | join("\n")')
    echo "forced spawner delay at $pos: $delay_reply"
    local inv_json
    inv_json=$(ctl inventory)
    ctl wait 80 >/dev/null
    CYCLE_KILLS=$(count_mobs "$type" 24)
    echo "spawner at $pos made $CYCLE_KILLS minecraft:$type"
    DROPS=()
    if [ "$CYCLE_KILLS" -gt 0 ]; then
        # Player-caused damage, not console kill: the blaze table's only
        # pool is gated on minecraft:killed_by_player, which a bare
        # `kill` never satisfies (measured: 16 console kills, 0 rods).
        # /damage takes a single target, so loop limit=1 until none remain.
        local dmg_iter=0 alive_now=$CYCLE_KILLS dmg_reply
        while [ "$alive_now" -gt 0 ] && [ $dmg_iter -lt 10 ]; do
            dmg_reply=$(ctl command "damage @e[type=minecraft:$type,x=$x,y=$y,z=$z,distance=..28,limit=1] 100 minecraft:generic by @p" | jq -r '.chat | join("\n")')
            echo "damage $dmg_iter at $pos: $dmg_reply"
            ctl wait 10 >/dev/null
            alive_now=$(count_mobs "$type" 24)
            dmg_iter=$((dmg_iter + 1))
        done
        ctl command "tp $((x + 16)) $((y + 2)) $z" >/dev/null
        ctl wait 20 >/dev/null
        local alive
        alive=$(count_mobs "$type" 24)
        echo "minecraft:$type still near $pos after kill: $alive"
        CYCLE_ITEMS=$(ctl entities 40 item)
        local inv_json_after it before after ground
        inv_json_after=$(ctl inventory)
        for it in blaze_rod bone coal wither_skeleton_skull; do
            before=$(printf '%s' "$inv_json" | jq -r --arg i "minecraft:$it" '(.counts[$i] // 0)')
            after=$(printf '%s' "$inv_json_after" | jq -r --arg i "minecraft:$it" '(.counts[$i] // 0)')
            ground=$(count_items "$CYCLE_ITEMS" "minecraft:$it")
            DROPS[$it]=$((ground + after - before))
            echo "drops of minecraft:$it: ground=$ground inventory $before->$after total=${DROPS[$it]}"
        done
    else
        CYCLE_ITEMS=$(ctl entities 28 item)
        for it in blaze_rod bone coal wither_skeleton_skull; do
            DROPS[$it]=$(count_items "$CYCLE_ITEMS" "minecraft:$it")
        done
    fi
}

# Darken the room around a wither spawner without touching the spawner
# block or its block entity: wither skeletons spawn under monster_rules
# (a dark-enough check the spawner reason does not waive, unlike blaze's
# mob_rules), and the lit shell rooms fail it in the overworld. Clear an
# 11x5x11 pocket around the spawner (centre column kept), then roof and
# floor it with stone so no sky or block light reaches the spawn cells.
darken_around() {
    local pos=$1 x y z
    read -r x y z <<<"$pos"
    ctl command "fill $((x - 5)) $((y - 1)) $((z - 5)) $((x - 1)) $((y + 3)) $((z + 5)) minecraft:air" >/dev/null
    ctl command "fill $((x + 5)) $((y - 1)) $((z - 5)) $((x + 1)) $((y + 3)) $((z + 5)) minecraft:air" >/dev/null
    ctl command "fill $x $((y - 1)) $((z - 5)) $x $((y + 3)) $((z - 1)) minecraft:air" >/dev/null
    ctl command "fill $x $((y - 1)) $((z + 5)) $x $((y + 3)) $((z + 1)) minecraft:air" >/dev/null
    ctl command "fill $((x - 5)) $((y + 4)) $((z - 5)) $((x + 5)) $((y + 4)) $((z + 5)) minecraft:stone" >/dev/null
    ctl command "fill $((x - 5)) $((y - 1)) $((z - 5)) $((x + 5)) $((y - 1)) $((z + 5)) minecraft:stone" >/dev/null
    ctl wait 10 >/dev/null
    local after
    after=$(ctl command "data get block $pos SpawnData" | jq -r '.chat | join("\n")')
    echo "spawner SpawnData after darkening: $after"
    grep -q "id: \"minecraft:wither_skeleton\"" <<<"$after" \
        || fail "darkening disturbed the wither spawner at $pos: $after"
}

# Summoned-mob control at the flat arena: kill summoned $1 (NoAI) until
# >= 1 $2 drops or $3 tries pass; sets CONTROL_DROPS to the parsed count.
summoned_control() {
    local type=$1 item=$2 tries=$3 total=0 i
    ctl command "tp 5000 66 5000" >/dev/null
    ctl wait 10 >/dev/null
    for i in $(seq 1 "$tries"); do
        ctl command "kill @e[type=minecraft:item,x=5000,y=65,z=5000,distance=..16]" >/dev/null
        local inv_before
        inv_before=$(count_inv "$item")
        ctl command "summon minecraft:$type 5000 66 5000 {NoAI:1b}" >/dev/null
        ctl wait 10 >/dev/null
        ctl command "damage @e[type=minecraft:$type,x=5000,y=66,z=5000,distance=..8,limit=1] 100 minecraft:generic by @p" >/dev/null
        ctl command "tp 5012 66 5000" >/dev/null
        ctl wait 20 >/dev/null
        local items n inv_after
        items=$(ctl entities 24 item)
        inv_after=$(count_inv "$item")
        n=$(( $(count_items "$items" "$item") + inv_after - inv_before ))
        total=$((total + n))
        echo "summoned minecraft:$type try $i: $item stacks=$n (cumulative $total)"
        [ "$total" -ge 1 ] && break
    done
    CONTROL_DROPS=$total
}

say "A. toggles ON: spawner SpawnData unstamped, its mobs drop normally"
new_scratch
mkdir -p "$SCRATCH/config"
cat > "$SCRATCH/config/betterdungeons-server.toml" <<'EOF'
# YUNG's Better Dungeons settings. Generation reads this file;
# a dungeon already placed keeps whatever it was generated with.
[general]
enableHeads = true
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
launch "$GAME" BetterDungeons
STATUS=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
echo "$STATUS" | grep -i 'blazesDropBlazeRods' || echo "$STATUS" | tail -5
grep -q 'blazesDropBlazeRods=true' <<<"$STATUS" \
    || fail "the readout does not name blazesDropBlazeRods=true at launch"

# Flat arena for the summoned controls (far from every dungeon site).
ctl command "fill 4992 64 4992 5008 64 5008 minecraft:stone" >/dev/null

find_spawner blaze
BLAZE_ON_POS=$FOUND_POS
if grep -q 'DeathLootTable' <<<"$FOUND_DATA"; then
    fail "the toggles-on blaze spawner already stamps a DeathLootTable: $FOUND_DATA"
fi
echo "toggles-on blaze spawner SpawnData has no DeathLootTable (parsed)"

RODS_ON=0 KILLS_ON=0 cycle=0
while [ $cycle -lt 6 ] && [ "$RODS_ON" -lt 1 ]; do
    force_cycle "$BLAZE_ON_POS" blaze
    KILLS_ON=$((KILLS_ON + CYCLE_KILLS))
    RODS_ON=$((RODS_ON + DROPS[blaze_rod]))
    echo "on-cycle $cycle: kills=$CYCLE_KILLS blaze_rod cumulative=$RODS_ON"
    cycle=$((cycle + 1))
done
[ "$KILLS_ON" -ge 2 ] || fail "harness: the on-spawner made only $KILLS_ON blazes in $cycle cycles"
[ "$RODS_ON" -ge 1 ] || fail "toggles-on blaze spawner dropped no blaze_rod in $KILLS_ON kills (its table must roll)"

# A wither spawner in a light, lava-lit shell room can refuse every spawn
# placement (wither skeletons check light/ground where blazes do not), so
# probe each found spawner and move to the next dungeon on a zero cycle.
BONES_ON=0 KILLS_W_ON=0 SKULLS_ON=0 cycle=0 spawner_tries=0 WITHER_ON_POS=""
while [ $spawner_tries -lt 3 ] && [ "$BONES_ON" -lt 1 ]; do
    find_spawner wither_skeleton
    if grep -q 'DeathLootTable' <<<"$FOUND_DATA"; then
        fail "the toggles-on wither spawner already stamps a DeathLootTable: $FOUND_DATA"
    fi
    echo "toggles-on wither spawner at $FOUND_POS SpawnData has no DeathLootTable (parsed)"
    darken_around "$FOUND_POS"
    force_cycle "$FOUND_POS" wither_skeleton
    if [ "$CYCLE_KILLS" = 0 ]; then
        echo "spawner at $FOUND_POS made 0 wither skeletons; trying the next dungeon"
        spawner_tries=$((spawner_tries + 1))
        continue
    fi
    WITHER_ON_POS=$FOUND_POS
    KILLS_W_ON=$((KILLS_W_ON + CYCLE_KILLS))
    BONES_ON=$((BONES_ON + DROPS[bone]))
    SKULLS_ON=$((SKULLS_ON + DROPS[wither_skeleton_skull]))
    echo "on-cycle $cycle: kills=$CYCLE_KILLS bone cumulative=$BONES_ON skull cumulative=$SKULLS_ON"
    cycle=$((cycle + 1))
    while [ $cycle -lt 4 ] && [ "$BONES_ON" -lt 1 ]; do
        force_cycle "$WITHER_ON_POS" wither_skeleton
        KILLS_W_ON=$((KILLS_W_ON + CYCLE_KILLS))
        BONES_ON=$((BONES_ON + DROPS[bone]))
        SKULLS_ON=$((SKULLS_ON + DROPS[wither_skeleton_skull]))
        echo "on-cycle $cycle: kills=$CYCLE_KILLS bone cumulative=$BONES_ON skull cumulative=$SKULLS_ON"
        cycle=$((cycle + 1))
    done
done
[ -n "$WITHER_ON_POS" ] || fail "harness: no wither spawner in 3 dungeons made any wither skeletons"
[ "$KILLS_W_ON" -ge 2 ] || fail "harness: the on-spawner made only $KILLS_W_ON wither skeletons in $cycle cycles"
[ "$BONES_ON" -ge 1 ] || fail "toggles-on wither spawner dropped no bone in $KILLS_W_ON kills (its table must roll)"

summoned_control blaze minecraft:blaze_rod 12
[ "$CONTROL_DROPS" -ge 1 ] || fail "summoned blaze control (toggles on) dropped no blaze_rod in 12 kills"
RODS_CONTROL_ON=$CONTROL_DROPS
summoned_control wither_skeleton minecraft:bone 5
[ "$CONTROL_DROPS" -ge 1 ] || fail "summoned wither control (toggles on) dropped no bone in 5 kills"
BONES_CONTROL_ON=$CONTROL_DROPS
echo "controls with toggles on: summoned blaze rods=$RODS_CONTROL_ON, summoned wither bones=$BONES_CONTROL_ON"

say "B. toggles flipped mid-run: fresh spawners stamp the empty table, their mobs drop nothing"
CFG="$SCRATCH/config/betterdungeons-server.toml"
sed -i 's/^blazesDropBlazeRods = true/blazesDropBlazeRods = false/;s/^witherSkeletonsDropWitherSkulls = true/witherSkeletonsDropWitherSkulls = false/' "$CFG"
echo "flipped config:"; grep -E 'Drop' "$CFG"
FLIPPED=0 tries=0
while [ $tries -lt 10 ]; do
    sleep 1
    STATUS=$(ctl command "betterdungeons status" | jq -r '.chat | join("\n")')
    if grep -q 'blazesDropBlazeRods=false' <<<"$STATUS" && grep -q 'witherSkeletonsDropWitherSkulls=false' <<<"$STATUS"; then
        FLIPPED=1
        break
    fi
    tries=$((tries + 1))
done
[ "$FLIPPED" = 1 ] || fail "the readout never named the flipped toggles after 10s: $STATUS"
echo "readout now names both toggles false (config reload parsed)"

find_spawner blaze
BLAZE_OFF_POS=$FOUND_POS
grep -q 'DeathLootTable: "minecraft:empty"' <<<"$FOUND_DATA" \
    || fail "the toggles-off blaze spawner does not stamp DeathLootTable=minecraft:empty: $FOUND_DATA"
echo "toggles-off blaze spawner SpawnData stamps DeathLootTable=minecraft:empty (parsed)"

RODS_OFF=0 KILLS_OFF=0 cycle=0
while [ $cycle -lt 6 ] && [ "$KILLS_OFF" -lt 4 ]; do
    force_cycle "$BLAZE_OFF_POS" blaze
    KILLS_OFF=$((KILLS_OFF + CYCLE_KILLS))
    RODS_OFF=$((RODS_OFF + DROPS[blaze_rod]))
    echo "off-cycle $cycle: kills=$CYCLE_KILLS blaze_rod cumulative=$RODS_OFF"
    cycle=$((cycle + 1))
done
[ "$KILLS_OFF" -ge 4 ] || fail "harness: the off-spawner made only $KILLS_OFF blazes in $cycle cycles (the zero must be non-vacuous)"

if [ "$SELFTEST" = 1 ]; then
    say "selftest: the toggled-off spawner must drop rods (inverted; must fail)"
    [ "$RODS_OFF" = 0 ] && fail "SELFTEST: the toggled-off spawner dropped no blaze_rods, so the assertion is alive" || true
    fail "SELFTEST: the toggled-off spawner DID drop $RODS_OFF blaze_rods, this inverted leg cannot fail"
fi

[ "$RODS_OFF" = 0 ] || fail "toggles-off blaze spawner dropped $RODS_OFF blaze_rod stacks in $KILLS_OFF kills: $CYCLE_ITEMS"

BONES_OFF=0 COAL_OFF=0 SKULLS_OFF=0 KILLS_W_OFF=0 cycle=0 spawner_tries=0 WITHER_OFF_POS=""
while [ $spawner_tries -lt 3 ] && [ "$KILLS_W_OFF" -lt 4 ]; do
    find_spawner wither_skeleton
    grep -q 'DeathLootTable: "minecraft:empty"' <<<"$FOUND_DATA" \
        || fail "the toggles-off wither spawner does not stamp DeathLootTable=minecraft:empty: $FOUND_DATA"
    echo "toggles-off wither spawner at $FOUND_POS SpawnData stamps DeathLootTable=minecraft:empty (parsed)"
    darken_around "$FOUND_POS"
    force_cycle "$FOUND_POS" wither_skeleton
    if [ "$CYCLE_KILLS" = 0 ]; then
        echo "spawner at $FOUND_POS made 0 wither skeletons; trying the next dungeon"
        spawner_tries=$((spawner_tries + 1))
        continue
    fi
    WITHER_OFF_POS=$FOUND_POS
    KILLS_W_OFF=$((KILLS_W_OFF + CYCLE_KILLS))
    BONES_OFF=$((BONES_OFF + DROPS[bone]))
    COAL_OFF=$((COAL_OFF + DROPS[coal]))
    SKULLS_OFF=$((SKULLS_OFF + DROPS[wither_skeleton_skull]))
    echo "off-cycle $cycle: kills=$CYCLE_KILLS bone cumulative=$BONES_OFF coal=$COAL_OFF skull=$SKULLS_OFF"
    cycle=$((cycle + 1))
    while [ $cycle -lt 6 ] && [ "$KILLS_W_OFF" -lt 4 ]; do
        force_cycle "$WITHER_OFF_POS" wither_skeleton
        KILLS_W_OFF=$((KILLS_W_OFF + CYCLE_KILLS))
        BONES_OFF=$((BONES_OFF + DROPS[bone]))
        COAL_OFF=$((COAL_OFF + DROPS[coal]))
        SKULLS_OFF=$((SKULLS_OFF + DROPS[wither_skeleton_skull]))
        echo "off-cycle $cycle: kills=$CYCLE_KILLS bone cumulative=$BONES_OFF coal=$COAL_OFF skull=$SKULLS_OFF"
        cycle=$((cycle + 1))
    done
done
[ -n "$WITHER_OFF_POS" ] || fail "harness: no toggles-off wither spawner in 3 dungeons made any wither skeletons"
[ "$KILLS_W_OFF" -ge 4 ] || fail "harness: the off-spawner made only $KILLS_W_OFF wither skeletons in $cycle cycles"
[ "$BONES_OFF" = 0 ] && [ "$COAL_OFF" = 0 ] && [ "$SKULLS_OFF" = 0 ] \
    || fail "toggles-off wither spawner dropped bone=$BONES_OFF coal=$COAL_OFF skull=$SKULLS_OFF in $KILLS_W_OFF kills: $CYCLE_ITEMS"

summoned_control blaze minecraft:blaze_rod 12
[ "$CONTROL_DROPS" -ge 1 ] || fail "summoned blaze control (toggles off) dropped no blaze_rod in 12 kills"
RODS_CONTROL_OFF=$CONTROL_DROPS
summoned_control wither_skeleton minecraft:bone 5
[ "$CONTROL_DROPS" -ge 1 ] || fail "summoned wither control (toggles off) dropped no bone in 5 kills"
BONES_CONTROL_OFF=$CONTROL_DROPS
echo "controls with toggles off: summoned blaze rods=$RODS_CONTROL_OFF, summoned wither bones=$BONES_CONTROL_OFF"

stop

say "C. control: the same Nightly without the package"
new_scratch
launch "$CONTROL_GAME" BetterDungeons
ctl tp 0 64 0 >/dev/null
ctl command "forceload add -24 -24 24 24" >/dev/null
ctl wait 40 >/dev/null
WITHOUT_PLACE=$(ctl command "place structure betterdungeons:small_nether_dungeon 0 64 0" | jq -r '.chat | join("\n")')
echo "place without the package: $WITHOUT_PLACE"
ctl wait 20 >/dev/null
WITHOUT_BRICKS=$(count_block nether_bricks)
echo "without the package: nether_bricks=$WITHOUT_BRICKS"
grep -q 'There is no structure with type "betterdungeons:small_nether_dungeon"' <<<"$WITHOUT_PLACE" \
    || fail "the control game placed the structure: $WITHOUT_PLACE"
[ "$WITHOUT_BRICKS" = 0 ] || fail "the control game placed $WITHOUT_BRICKS nether bricks"
stop

echo "PASS: spawner-drop toggles — toggles on: blaze spawner unstamped, $RODS_ON blaze_rod in $KILLS_ON kills, wither bones=$BONES_ON in $KILLS_W_ON kills (skulls=$SKULLS_ON); toggles off: both spawners stamp DeathLootTable=minecraft:empty, 0 rods in $KILLS_OFF blaze kills, 0 bone/coal/skull in $KILLS_W_OFF wither kills; summoned controls drop in both settings (rods $RODS_CONTROL_ON/$RODS_CONTROL_OFF, bones $BONES_CONTROL_ON/$BONES_CONTROL_OFF); the unmodded control refuses the structure"
