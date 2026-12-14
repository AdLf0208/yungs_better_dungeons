# betterdungeons — YUNG's Better Dungeons for Horizon

Slice 1: **one dungeon, placed in a real level**, assembled by this port's own
structure type from the jar's carried jigsaw templates.

| | |
|---|---|
| mod | YUNG's Better Dungeons 1.21.1-NeoForge-5.1.4 (YUNGNICKYOUNG, Acarii) |
| class · tier · kind · role | `content` · `data` · `mech` · `core` (ledger row), ported as a **deep** job: the structures are assembled by a Java type |
| licence | **LGPL-3.0-only — rank 1 (copyleft, publishable)** |
| pins | Horizon API/SDK `0b14f8acfd97fa2c750e42795249dcc981178ca4`, mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, `api = "0.2"`, version `0.2.0` (first publication) |
| package | `betterdungeons.hmod` — 32 files, 83,682 B, SHA-256 `561c09a5…d50c26` (built twice, byte-identical) |
| in-game | **PASS** at the launcher nightly `0b14f8a`: `/place structure betterdungeons:small_dungeon` places the dungeon; the control Nightly answers `There is no structure with type "betterdungeons:small_dungeon"` |

## Licence evidence (read from the artefacts, not assumed)

- `META-INF/neoforge.mods.toml`: `license="LGPLv3"`, authors `YUNGNICKYOUNG,
  Acarii`, and a required dependency on `yungsapi` ≥ `1.21.1-NeoForge-5.1.3`.
- The jar ships `LICENSE_YungsBetterDungeons` (7,815 B) — the LGPL-3.0 text; it is
  carried as `LICENSE`.
- The upstream repository `YUNG-GANG/YUNGs-Better-Dungeons` (cloned `--depth 1`,
  HEAD `631719b` = v6.1.1) has a **single root `LICENSE`**, the LGPL-3.0 text, and
  **no** `ASSET_LICENSE` — so there is no separate asset rider (contrast
  `twilightforest`, whose `ASSET_LICENSE` is CC-BY-NC-SA-4.0). The templates,
  loot tables, biome tag and lang file therefore travel under LGPL-3.0-only.
- Rank 1 is publishable under the same licence with the complete corresponding
  source (this crate). Local-only until the maintainer approves publishing
  (ARCHITECTURE §8).

## Jar inventory (measured; this is the slice's scope evidence)

482 entries, 782,160 B. Tools: `ports/_shared/evidence/betterdungeons/tools/inventory.py`
and `nbt_dump.py` (read-only), output `ports/_shared/evidence/betterdungeons/inventory-small_dungeon.json`.

| family | count |
|---|---:|
| `.nbt` templates | **227** |
| `worldgen/template_pool/**.json` | **33** |
| `worldgen/processor_list/**.json` | **12** |
| `worldgen/structure/*.json` | **5** (`skeleton_dungeon`, `small_dungeon`, `small_nether_dungeon`, `spider_dungeon`, `zombie_dungeon`) |
| `worldgen/structure_set/*.json` | **5** |
| `loot_table/**.json` | 8 |
| `tags/worldgen/biome/has_structure/*.json` | 5 |
| `tags/worldgen/structure/better_dungeons.json` | 1 (the aggregate tag) |
| `neoforge|forge/biome_modifier/*.json` | 2 (`vanilla_dungeon_removal`) |
| `assets/betterdungeons/lang/*.json` | 6 |

**The brief and ARCHITECTURE §3 quote 227 `.nbt`, 38 pools, 17 processor lists, 6
structures.** The artifact says 33, 12 and 5. The difference is a counting one:
33 pools + 5 structure sets = 38 and 12 processor lists + 5 structure sets = 17,
and the "6th structure" is the aggregate `better_dungeons` **tag**, not a
structure definition. Recorded here rather than repeating the larger numbers.

### The slice's own content (16 templates, 25 block kinds, 3 251 blocks)

| | |
|---|---|
| shells | `small_shell_5x5`, `7x5`, `7x7`, `9x5`, `9x7`, `9x9` — 319/413/535/507/657/807 blocks |
| loot piles | `loot_pile_0`…`8` (2x2x2 or 2x1x2) and `loot_pile_empty` (1x1x1) |
| distinct blocks in the palette | 25 |
| jigsaw connectors | 5 per shell (4 loot-pile + the start anchor `betterdungeons:small_dungeon_anchor`), 1 per loot pile |
| block entities | chest ×48 (`minecraft:chests/simple_dungeon`), banner ×36 (patterns empty), spawner ×6, barrel ×5 (`betterdungeons:small_dungeon/chests/loot_piles`), skull ×5, jukebox ×1, furnace ×1 |
| entities | 0 |
| processor types used | 12 of the mod's own + `minecraft:rule` |

## The approach, and why

`horizon/docs/modpacks.md` puts this mod at **tier data**; the job is `deep`
because the structure *type* is code. ARCHITECTURE §3's structure-type row is the
charter (and records the corrected measurement above), §8 supplies
`StructuresRegistrar`/`StructureType`/`StructurePiece`/`StructureRandom`.

**Two engine facts decided the shape, both measured:**

1. `crates/horizon-world/src/worldgen/structure/processor.rs:748-800` refuses an
   unknown `processor_type` (`DecodeError::Field`). The jar's four processor lists
   start with the mod's own types (`betterdungeons:small_dungeon_banner_processor`
   and ten others), so **carrying them as data is fatal**: the pool would not
   decode and the structure would never generate. The eleven processors are only
   reachable as code.
2. The SDK registers structure types
   (`world/structure_type.rs`, `parts/structures.rs:19`), and a data-pack
   structure with `"type": "betterdungeons:small_dungeon_type"` then generates by
   that type. This is the sanctioned route and it is what the port uses.

So the port owns the assembly **and** the decoration, and the jar's pools and
processor lists are carried as `carry-work/jar/` evidence whose loadable form is
the generated Rust (`src/pools.rs`), proved equal by `tools/gen_tables.py --check`.

### Measured, and worth recording: the pin's engine also assembles YUNG structures

At the *game* pin `1d63e0a` the engine already implements `yungsapi:yung_jigsaw`:
`worldgen/structure/start.rs:346` maps that type to `jigsaw::Draws::Yung`, and
`jigsaw.rs` implements YUNG's weighted draws, priority entries and `max_count`
limits, including the `yungsapi:yung_single_element` element type
(`jigsaw.rs:144`). So on that pin a *data-only* carry could have assembled the
same dungeon — with the eleven Java processors still missing. Slice 2+ may revisit
whether the extra fidelity of the engine's assembler is worth preferring over this
port's own for the remaining structures; the port keeps its own type because
(a) the campaign may not register or depend on a library type it does not own,
(b) the processors need Rust regardless, and (c) the SDK's registrar is the
documented route for a mod's structure.

## What the port does (files)

| file | role |
|---|---|
| `src/lib.rs` | the one `#[mod_api::horizon_mod] impl Hooks`: `register`, `register_commands`, `run_mod_command` |
| `src/runtime.rs` | **pure** logic, no `mod_api` type: jigsaw assembly, rotation/attach rules, box tests, the twelve processors as decisions over a `World` trait, the chest/banner caps, the readout. 26 tests |
| `src/support.rs` | the glue: `register_structure_type("small_dungeon_type", …)`, one `block_key` per carried state, `StructureType::find_generation_point`, `StructurePiece` (place, save, load), `/betterdungeons` |
| `src/templates.rs` | **generated**: 149 block states with their four rotations resolved, 16 templates (blocks + jigsaw connectors + payloads), the loot-table ids |
| `src/pools.rs` | **generated**: 2 pools with the jar's weights/order/`max_count`, 4 processor lists with their parameters and rule rows, the structure definition |
| `tools/gen_tables.py` | jar → those two files; `--check` regenerates and diffs |
| `tools/carry.py` | jar → the package's content; `--check` proves the bytes |
| `tools/check_content.py --check` | both, plus the 26.3 registry and the package's shape |
| `tools/check.sh` | the ladder (test, clippy, fmt, build, check, fits, content) |
| `tools/e2e.sh` | the in-game leg, including its own control leg |

## The SDK structure surface this port uses (quoted)

- `StructureType` (`api-source/crates/horizon-mod-vocab/src/world/structure_type.rs`):
  `fn find_generation_point(&self, context: &mut dyn GenerationContext) -> Option<FoundStructure>;`
  `fn load_piece(&self, metadata: &dyn BlockMetadata, tag: &Compound) -> Result<Arc<dyn StructurePiece>, StructureError>;`
  `fn after_place(&self, _context: &mut dyn PieceContext, _pieces: &[BoundingBox]) -> Result<(), StructureError> { Ok(()) }`
- `StructurePiece`: `fn bounding_box(&self) -> BoundingBox;`
  `fn post_process(&self, context: &mut dyn PieceContext) -> Result<(), StructureError>;`
  `fn add_additional_save_data(&self, tag: &mut Compound);`
- `StructuresRegistrar` (`parts/structures.rs:19`):
  `pub fn register_structure_type<T: crate::StructureType>(&mut self, name: &str, ty: T)`
  — the type's id lives in the calling mod's namespace.
- `GenerationContext`: `metadata()`, `chunk() -> ChunkPos`, `seed() -> i64`,
  `min_y()`, `max_y()`, `random() -> &mut dyn StructureRandom`,
  `base_height()`, `base_columns()`, `noise_column()`, `noise_biome()`,
  `column_has_valid_biome()`, `config() -> Arc<Tag>`.
- `PieceContext`: `metadata()`, `chunk()`, `chunk_box()`, `random()`, `state()`,
  `state_with()`, `is_air()`, `block()`, `set_block()`, `height()`,
  `solid_render()`, `entity()`, `block_entity()`.
- `StructureRandom`: `next_int_bound(i32) -> i32`, `next_long()`, `next_float()`,
  `next_double()`, `next_boolean()` — the port implements `runtime::Rng` over it,
  so the draws are the game's own `WorldgenRandom`.
- `BlockState::of(metadata, block: BlockKey, &[StateConstraint])` and
  `BlockMetadata::name(BlockKey)`; `BlocksRegistrar::block_key(&str) -> BlockKey`.
- `FoundStructure { position: [i32; 3], pieces: Vec<Arc<dyn StructurePiece>> }`.

## The jigsaw design (and what it drops)

`runtime::assemble` follows `JigsawManager.getStartPiece` +
`JigsawStructureAssembler.chooseCandidateFromPool`:

1. **Start element**: the pool's entries shuffled (`Util.shuffle`: Fisher–Yates
   from the end), then a weighted draw (`nextInt(total) + 1`, subtract, first
   ≤ 0), with the element's `max_count`/depth limits removing candidates.
2. **Rotation**: `Rotation.getRandom` = one of four, drawn from the context's
   random.
3. **Start position**: `(chunk.minX + x_offset, start_height, chunk.minZ + z_offset)`
   — the jar sets neither offset — with `start_height` a uniform absolute −50..50.
4. **The anchor**: the piece is shifted so the jigsaw named
   `betterdungeons:small_dungeon_anchor` sits exactly on that position
   (`getPosOfJigsawBlockWithName`).
5. **Expansion**: breadth-first over the pieces' connectors, each piece's list
   shuffled; for each connector, draw from its `pool` (only the payload pool here),
   and for each candidate element try the four rotations until a child connector
   *as rotated* faces the parent (`canAttach`: opposite fronts, equal tops,
   `child.name == parent.target`), the piece fits the level's Y range, and it is
   inside the structure's box (`max_distance_from_center`) without overlapping a
   placed piece.
6. **The inside-target rule** (YUNG's own): a connector whose target cell lies
   inside the parent piece gets a fresh octree bounded by the parent with no boxes
   in it, so its child need only fit *inside the parent* — that is how the loot
   piles sit in the room. Reproduced as measured, and tested
   (`siblings_never_overlap_and_children_stay_in_their_parent`).
7. **The depth cap**: `size` 10 from the jar; a piece at depth = size only tries
   the fallback pool.
8. **Connectors become their `final_state`** (`JigsawReplacementProcessor`):
   every carried connector's `final_state` is `minecraft:air`.

Dropped, with what forced it:

- **`JigsawJunction` bookkeeping.** Only terrain adaptation's beardifier reads it,
  and this structure declares no `terrain_adaptation`; the engine's own
  `PieceBeardifier` is left at its default. (`JigsawStructureAssembler` lines
  527-568.)
- **The non-rigid "surface height" branch** (`settings.chunkGenerator
  .getFirstFreeHeight(WORLD_SURFACE_WG, …)`, assembler lines 450-514). Every
  carried pool element is `"projection": "rigid"`, and the generator refuses a
  non-rigid element rather than guessing; the branch is unreachable for this
  structure.
- **`use_expansion_hack`** — the jar's JSON sets `false`; the generator refuses a
  config that turns it on.
- **The `/locate` semantics of `start_jigsaw_name`** beyond the anchor offset: the
  engine's own `locate` answers from the structure set, which this port does not
  control.
- **The mod's config file** (`bannerMaxCount` 2, `chestMinCount` 1,
  `chestMaxCount` 2, `enableHeads`, `enableNetherBlocks`, `enableOreProps`, all at
  their defaults) — compiled in as `runtime::settings`; the config screen and the
  `removeVanillaDungeons` option (a biome modifier) are out of scope.
- **The other five structures, the aggregate tag and the two biome modifiers.**
- **YUNG's structure conditions / priorities / deadend pools / modifiers /
  `delay_generation`.** None of the seventeen carried elements sets any of them;
  the generator *refuses* an element field it does not carry (`tools/gen_tables.py`,
  the `unknown` sets), so a future data change fails loudly instead of being
  silently dropped.

## Content carried (jar → package)

| jar entry | package | transform |
|---|---|---|
| `structure/small_dungeon/**/*.nbt` (16) | same path | verbatim |
| `loot_table/small_dungeon/chests/loot_piles.json` | same | verbatim |
| `tags/worldgen/biome/has_structure/small_dungeon.json` | same | verbatim |
| `worldgen/structure_set/small_dungeons.json` | same | verbatim |
| `worldgen/structure/small_dungeon.json` | same | **only `type`** → `betterdungeons:small_dungeon_type` |
| `assets/betterdungeons/lang/en_us.json` | same | verbatim |
| `LICENSE_YungsBetterDungeons` | `LICENSE` | verbatim |
| 2 template pools + 4 processor lists | `carry-work/jar/…` | verbatim, **not packaged** (see above) |

`tools/carry.py --check` proves all 28 carried files (16 templates + 12 others)
plus the jar's own SHA-256; `tools/check_content.py --check` additionally proves
the packaged `data/` and `assets/` carry **nothing** the manifest does not
explain.

### 1.21.1 → 26.3 block renames

The templates are 1.21.1 data (`DataVersion` 3955). Exactly one palette block was
renamed by 26.3: **`minecraft:chain` → `minecraft:iron_chain`**. The generator
maps it (`RENAMES`) and refuses any name the 26.3 registry lacks and any property
or value the 26.3 model-state table does not accept — so the rename and the whole
palette are checked, not assumed.

## Review fixes (2026-11-18)

The reviewer's source review of PR #1301 (`var/review-all/1301-betterdungeons.md`) left one
robustness note; it is fixed in **0.2.1** (`84528 B`, sha256 `f065f52799f61ba46b71738abf115d8393d4d7fdf9fa4b1124e3025a5675ce8c`).

- **`src/runtime.rs:1348` — a support leg trusted `MinY` from saved-piece NBT, so a malformed or
  edited save could make the walk allocate down to the dimension floor before `post_process` clipped
  the writes.** The walk's floor is now `runtime::leg_floor(saved_min_y)`, clamped to the engine's
  writable Y range (`WORLD_MIN_Y = -2032` … `WORLD_MAX_Y = 2031`, the bounds a `DimensionSettings`
  may name), so a leg allocates at most that many blocks whatever the save says. Tests:
  `runtime::tests::a_leg_floor_is_bounded_by_the_engines_writable_range` and
  `…::a_malformed_leg_stops_at_the_world_floor_instead_of_allocating` (a `MinY` of `i32::MIN` over
  a void world yields a bounded column instead of an unbounded allocation).

**In-game leg:** `ports/tools/launcher-game.sh run betterdungeons` → `PASS` + `E2E EXIT:0`, control
`FAIL: the engine did not place the structure` + `EXIT:1`, recorded in
`ports/_shared/evidence/betterdungeons-e2e/`.

## Verification

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

### Pure logic (26 tests, `cargo test --offline`)

`26 passed; 0 failed`. Fail-capable cases, each of which would fail if the
behaviour were wrong:

| test | what it pins |
|---|---|
| `every_generated_element_names_a_carried_template_and_processor_list` | the generated tables are internally complete |
| `every_generated_processor_step_is_one_this_port_implements` | no processor kind is silently unimplemented |
| `the_state_table_and_its_rotations_agree`, `every_state_rotation_is_a_state` | `ROTATED` has a row per state and four turns is the identity |
| `a_rotation_turns_facing_and_keeps_turning` | stairs `facing` north→east→south; north = east at 180° |
| `a_skull_rotation_moves_four_sixteenths_per_quarter_turn` | skull `rotation` 13 → 1 → 5 → 9 (16-step direction) |
| `a_loot_pile_attaches_to_every_shell_connector` | the attach predicate finds a rotation for all four connectors |
| `the_assembly_is_deterministic_for_a_seed` | same seed → identical pieces; a different seed differs |
| `the_anchor_sits_on_the_chunk_corner_at_the_drawn_height` | 32 seeds: the anchor is at `(32, y∈[-50,50], 48)` |
| `a_start_is_a_shell_and_its_children_are_loot_piles` | 16 seeds: piece 0 is a shell, the rest are piles at depth 1 |
| `siblings_never_overlap_and_children_stay_in_their_parent` | 64 seeds: no two children share a block, all fit the parent |
| `the_start_pool_draw_matches_the_jar_weights` | the 5x5 weight is 4 of 24, and 1 200 seeds draw it 10-28 % of the time |
| `a_max_count_element_is_refused_after_its_limit` | `loot_pile_0` (max 1) never appears twice |
| `a_pool_whose_entries_are_all_at_their_limit_yields_nothing` | the prop limits hold and a structure is at most 5 pieces |
| `a_config_the_tables_cannot_describe_is_refused` | a size/anchor the tables do not carry → `Unsupported` |
| `the_decoration_keeps_at_most_two_chests_and_two_banners` | 64 seeds: 1–2 chests, ≤ 2 banners |
| `a_chest_is_removed_only_after_the_minimum_is_kept` | with a world of air, 1–2 chests survive |
| `a_sea_pickle_becomes_a_lit_or_unlit_candle` | the candle processor writes a candle state |
| `a_support_leg_reaches_the_floor_and_stops_in_stone` | 9 stone-brick legs from y=29 to 21, stopping in stone |
| `a_rule_replaces_only_matching_states` | the jar's third rule turns air into cave air |
| `the_readout_names_the_registered_type_and_a_piece_count` | `/betterdungeons status` says 16/2/4 and 5 pieces |
| `support`: `a_saved_piece_round_trips_through_its_own_fields` | save → load gives the same `Piece` |
| `support`: `the_carried_config_decodes_to_the_carried_cap` | the NBT config decodes and is supported |
| `support`: `a_banner_carries_its_patterns_and_name`, `a_spawner_carries_its_mob_in_both_fields` | the block-entity NBT the processors write |

### The ladder (`tools/check.sh`, one build-slot lease)

| step | result |
|---|---|
| `cargo test --offline` | 26 passed, 0 failed |
| `cargo clippy --offline --all-targets -- -D warnings` | 0 warnings |
| `cargo fmt --check` | clean |
| `cargo horizon-mod build` (after `rm -f Cargo.lock`) | `betterdungeons.hmod` |
| `cargo horizon-mod check betterdungeons.hmod` | exit 0 — native-mod, `native-1/0b14f8ac…/e59da909…`, for 26.3, 83,682 B |
| `cargo horizon-mod fits betterdungeons.hmod` | exit 0 — `0b14f8a  made for` |
| `python3 tools/check_content.py --check` | `CONTENT CHECK:PASS` (bytes, tables, registry, shape) |
| built twice in one lease | byte-identical: `561c09a5104489eb6c4acf9073467c5c2cf5d0d0a4feda628792e1a908d50c26` |

Package: 32 entries — `horizon-mod.toml`, `Cargo.toml`, `src/{lib,runtime,support,templates,pools}.rs`,
16 templates, the loot table, the biome tag, the structure and structure-set
definitions, the lang file, `LICENSE`, `LICENSE-NOTICE.md`, `README.md`,
`uses.json`. **No `Cargo.lock`.** `uses.json` records
`handle:Registrar::register_structure_type`, `method:BlocksRegistrar::block_key`,
`method:StructurePiece::{bounding_box,post_process,add_additional_save_data}`,
`hook:register_commands`, `hook:run_mod_command` and `method:Commands::feedback`
— the code half wired to the SDK.

### In-game (launcher `0.2.78`, nightly `0b14f8a`)

`ports/tools/launcher-game.sh run betterdungeons` compiles the package into a game
at the SDK pin and runs `tools/e2e.sh`. Evidence:
`ports/_shared/evidence/betterdungeons-e2e/` (`e2e-launcher.log`,
`e2e-launcher-control.log`, `e2e-launcher-selftest.log`);
`python3 ports/tools/check-e2e-logs.py betterdungeons-e2e --strict` → `logs=3 ok=3
missing-exit=0 bad-exit=0`.

| leg | result |
|---|---|
| modded | **`PASS:` + `E2E EXIT:0`** |
| control (`GAME=$CONTROL_GAME`, the same Nightly without the package) | `FAIL: the engine did not place the structure: There is no structure with type "betterdungeons:small_dungeon"` + `E2E EXIT:1` |
| selftest (`SELFTEST=1`, the block assertion inverted) | `FAIL: SELFTEST: the dungeon is in the box, so the assertion is alive` + `E2E EXIT:1` |

What the modded run measured, in one headless world (seed 20261105, creative),
with the start box force-loaded **before** the place:

| | before the place | after `/place structure betterdungeons:small_dungeon 0 64 0` |
|---|---:|---:|
| `minecraft:stone_bricks` | 0 | **20** |
| `minecraft:polished_andesite` | 0 | **4** |
| `minecraft:mossy_cobblestone` | 0 | **107** |
| `minecraft:cave_air` | 0 | **331** |
| `minecraft:spawner` | 0 | **1** |
| `minecraft:chest` | 0 | **2** |
| `minecraft:yellow_stained_glass` (leg placeholders) | 0 | **0** (the leg processor replaced them) |
| `minecraft:cyan_stained_glass` (lamp placeholders) | 0 | **0** (the ceiling-lamp processor replaced them) |

and the block entities the decoration wrote:

```text
0, 44, 0 has the following block data: {entity: {id: "minecraft:skeleton"}}
-4, 44, -2 has the following block data: "minecraft:chests/simple_dungeon"
```

The spawner carries a dungeon mob (the `MobSpawnerProcessor`), the chest a loot
table, and the count is 2 — the structure-wide `chestMaxCount` holding in game.
`/betterdungeons status` answered in the same run:

```text
sample: chunk (2, 3), seed 20261105 -> 5 pieces at (32, 6, 48)
  #0 …/shells/small_shell_7x5 depth 0 rotation cw90 at (29, 4, 44) 7x7x9
  #1 …/loot_piles/loot_pile_1 depth 1 rotation cw180 at (30, 5, 45) 2x2x2
  #2 …/loot_piles/loot_pile_empty depth 1 rotation ccw90 at (33, 5, 46) 1x1x1
  #3 …/loot_piles/loot_pile_5 depth 1 rotation cw90 at (30, 5, 50) 2x1x2
  #4 …/loot_piles/loot_pile_8 depth 1 rotation none at (33, 5, 50) 2x2x2
```

The control Nightly, same world name and seed: `/betterdungeons status` → `Unknown
or incomplete command`, `/place structure betterdungeons:small_dungeon …` → `There
is no structure with type "betterdungeons:small_dungeon"`, and the search box stays
empty (0 stone bricks). So the dungeon in the modded leg cannot come from the
engine or from the terrain.

Also measured in a probe run on the same pin: `/locate structure
betterdungeons:small_dungeon` answers `[848, ~, 816] (238 blocks away)`, i.e. the
carried `structure_set` is registered and the type is reachable through natural
generation, not only through `/place`.

## Gaps (with file:line)

1. **Only one of the five structures.** `skeleton_dungeon`, `zombie_dungeon`,
   `small_nether_dungeon` and `spider_dungeon` are not carried. The last two use
   the mod's **own Java structure types** (`betterdungeons:small_nether_dungeon`,
   `betterdungeons:spider_dungeon` in `worldgen/structure/{small_nether_dungeon,
   spider_dungeon}.json`), with hand-written pieces
   (`Common/…/world/structure/spider_dungeon/piece/*.java`) — a later slice with
   its own `StructureType`s.
2. **Gap 2 carried in slice 7 (below), with one part blocked.** The aggregate
   `better_dungeons` structure tag and the `vanilla_dungeon_removal` biome
   modifier are implemented. The jar's two `remove_*_feature_in` files are
   `yungsapi`-namespaced structure tags (`remove_basalt_columns_feature_in`,
   `remove_delta_feature_in`), not modifiers in this jar: their consumer is
   the unported yungsapi library, so they stand
   `blocked(yungsapi namespace not owned; consumer modifier absent)`.
3. **The config file** — closed in slice 8 (below): `betterdungeons-server.toml`
   (`ConfigKind::Server`) parsed into `runtime::settings::Settings` and read at
   generation; the spawner-drop and zombie-staircase toggles are parsed/named
   but `blocked(...)` there. No config screen.
4. **`start_height`'s `x_offset_in_chunk`/`z_offset_in_chunk`**: the jar omits
   both (default 0) and the port only implements the default; a pack that sets
   them is refused (`config_supported`).
5. **Saved pieces are re-derived from the template, not from a stored block list**
   (`src/support.rs::saved_spec`): the engine saves `BB`/`O`/`GD` and this port
   adds `Template`/`Rotation`/`Seed`/`Chests`/`Banners`/`MinY`. A structure saved
   by a *different* mod version (different processor list) would load its template
   with this port's chain — documented, not solved.
6. **Liquid settings** — closed in slice 9 (below): decoded into
   `runtime::Config`/`Piece`, gated in `config_supported`, applied in
   `decorate` (`LiquidSettings`), and proved in game into a water column.
7. **`spawn_overrides`** — closed in slice 9 for the three packs: the pin
   engine does consume them (`horizon-client` `StructureSpawns`), and the
   carried 1.21.1 `minCount`/`maxCount` pairs are now converted to 26.3's
   `count` shape (the loader reads `count` only).

## Upstream defects fixed

The rule is "fix the defect in the port, record it". Three findings, and what the
port does instead:

1. **The loot-pile pool's `name` disagrees with its own id.**
   `worldgen/template_pool/small_dungeon_loot_piles.json` says
   `"name": "betterdungeons:small_dungeon/small_dungeon_loot_piles"`, while the
   shell connectors ask for `betterdungeons:small_dungeon_loot_piles`
   (`structure/small_dungeon/shells/*.nbt`, the jigsaw `pool` field) and the
   registry id is the file's path. Vanilla's `StructureTemplatePool` codec has no
   `name` field, so the value is dead data — but a reader (and this port's
   generator, at first) can take it for the id and then find no pool. **The port
   uses the registry id (the path)**, ignores the `name` field, and records why
   (`tools/gen_tables.py::pool_id`). A user notices nothing; a maintainer stops
   chasing a pool that "does not exist".
2. **The ceiling-prop processor tests the wrong block for the 2-tall prop.**
   `SmallDungeonCeilingPropProcessor.java` reads
   `levelReader.getBlockState(pos.above(2))` for the brown-glass prop but then
   asks `isFaceSturdy(pos.above(), DOWN)` — the position it reads and the face it
   tests are two different blocks, so a 2-tall prop can hang under a non-solid
   ceiling (or be dropped under a solid one). **The port tests the face at
   `above(2)` for the brown prop** (`src/runtime.rs::ceiling_prop`), which is what
   the comment above the code says the check is for ("if ceiling isn't solid,
   place air since we don't want floating props"). Worth an upstream report.
3. **`minecraft:chain` no longer exists at 26.3.** The 1.21.1 templates name it;
   26.3 renamed it `minecraft:iron_chain` (the mod's own newer source already uses
   `Blocks.IRON_CHAIN`). The generator maps it and verifies the target against the
   26.3 registry, so the ceiling chains are placed rather than silently dropped by
   a failed state lookup.

## Traps new to this port (for the next structure job)

1. **The engine's working directory is where `saves/` goes**, not `HORIZON_HOME`.
   The first e2e run left `saves/BetterDungeons` in the campaign root, and the
   second run reopened it — the "before" counts were the previous run's dungeon.
   `tools/e2e.sh` now `cd`s into its scratch dir.
2. **`/place structure` writes nothing into a chunk that is not settled.** The
   first manual attempt at `(1000, 64, 1000)` reported success and placed no
   blocks; the same command next to a loaded spawn chunk placed the dungeon. The
   script force-loads the start box (`forceload remove all` then `add -24 -24 24
   24`) and waits before the place, and asserts the force-load reply.
3. **A stopped game leaves its socket file**, and the next `launch` on the same
   path fails; `rm -f "$SOCK"` before every launch.
4. **`forceload` takes block coordinates**, not chunk ones (`add 61 61 63 63` →
   "Marked chunk [3, 3]").
5. **A pool's registry id is its file path**, not its `name` field (defect 1).
6. **`minecraft:spawner` is the block id**; `minecraft:mob_spawner` is the block
   *entity* id. `find-block mob_spawner` finds nothing while the block is there.
7. **`/place structure` reports success for a structure whose type generated
   nothing** — the command's message is not the proof. The block scan (before/after)
   is, which is why the e2e counts blocks rather than trusting the reply.

## Publishing (first publication)

`0.2.0`, first publication: **LGPL-3.0-only**, the licence the jar declares, with
the complete corresponding source in the repository (this crate) and the original
copyright and licence notice (`LICENSE`, `LICENSE-NOTICE.md`). Nothing is
submitted yet; local-only until the maintainer approves (ARCHITECTURE §8). The
next version is a new package (`0.2.1`) — the registry refuses a duplicate while
an older version's PR is open.

**Licence correction (2026-11-25):** the jar is **LGPL-3.0-only**, not
`LGPL-3.0-or-later`. The SPDX id in `Cargo.toml`, the manifest notice and this
file are the authority; the brief's `or-later` wording was wrong and is retracted.

## Slice 2 — skeleton_dungeon + zombie_dungeon (0.2.2, held candidate)

**Status: `blocked(in-game-green: launcher-sdk-assets)`.** Every non-game gate is
green; the green in-game leg never ran, so 0.2.2 is a held candidate and must
not be published as verified. No registry or PR calls were made.

### Gate (evidence, no code written before it)

| question | result |
|---|---|
| jigsaw data route at the pin | **yes** — cached `0b14f8a` engine `worldgen/structure/start.rs:372` maps `yungsapi:yung_jigsaw` to `jigsaw::Draws::Yung`; both jar definitions use that type verbatim |
| custom processor types | **refused** — `processor.rs:876` returns `DecodeError::Field("structure processor type")` for unknown ids; the carry drops all 84 Java processor uses and keeps the `minecraft:rule` chains, exactly as `betterstrongholds` does |
| Java-typed structures' `StructureType` | **stamped, not blocked** — `handle:Registrar::register_structure_type`, signature `fn register_structure_type<T: StructureType>(&mut self, _: &str, _: T)`, full hash in `ports/_shared/sdk/0b14f8a/surface.json`; those two are a later *native* slice, not this data slice |
| 26.3 schema | **passes** — 959 palette entries across 128 templates resolve in `registries.json`/`model-states.json` after one rename (below) |

### Red in-game leg — verbatim, against the previous (0.2.1) game

```
place betterdungeons:skeleton_dungeon reply: There is no structure with type "betterdungeons:skeleton_dungeon"
after betterdungeons:skeleton_dungeon: stone_bricks=0 mossy_stone_bricks=0 cave_air=0 spawners=0 chests=0
FAIL: the engine did not place betterdungeons:skeleton_dungeon: There is no structure with type "betterdungeons:skeleton_dungeon"
E2E EXIT:1
```

`ports/_shared/evidence/betterdungeons-e2e/e2e-new-red.log`; the previous game is
the exported 0.2.1 build at `~/.cache/horizon-e2e/0b14f8a/betterdungeons`, so the
red is genuinely against the package this slice extends.

### What was carried

`tools/carry_new.py` selects the two families out of the pinned
`horizon-port-pack check` output (`carry-work/new-carry/carry/`, 317 files total;
the two families are 169 of them, 242,786 B). The oracle is the tool's own 26.3
carry, not a hand-written approximation; `tools/carry_new.py --check` re-derives
every byte and proves the schema.

| family | templates | pools | processor lists | loot tables | other |
|---|---:|---:|---:|---:|---|
| `skeleton_dungeon` | 59 | 10 + start pool | 1 | 2 | structure, structure set, biome tag |
| `zombie_dungeon` | 69 | 17 + start pool | 2 | 3 | structure, structure set, biome tag |

TDD: `python3 tools/carry_new.py --check` **red** before the carry —
`MISSING: no carry-new-manifest.json (the two families are not carried)`, exit 1
(`new-structures-red.log`); **green** after — `NEW STRUCTURES CHECK:PASS`, exit 0
(`new-structures-green.log`). `tools/check_content.py --check` now runs all three
carry checks and reports `CONTENT CHECK:PASS` (197 carried files, 149 Rust states,
67 biome ids).

### Upstream defect fixed

The one skeleton stair template (`structure/skeleton_dungeon/stair2/stair2_3.nbt`)
names `minecraft:chain`, renamed to `minecraft:iron_chain` at 26.3. Slice 1 fixed
this in its generated Rust tables; a data carry has to patch the NBT itself.
`carry_new.py` decompresses the gzip NBT, replaces the length-prefixed string
(`\x00\x0f` → `\x00\x14`) and re-gzips with `mtime=0`. The check refuses any
carried NBT that still names `minecraft:chain`; a user sees a chain where the
Java template intended one instead of a dropped block.

### Verification

- `cargo test --offline`: **28 passed, 0 failed** (`sdk-test.log`)
- `cargo clippy --offline --all-targets -- -D warnings`: 0 warnings
- `cargo fmt --check`: clean
- `cargo horizon-mod build`: `betterdungeons.hmod`, **249,094 B**, SHA-256
  `5fc87ca3963402f842af564d1a4977b9fccdf1c96414b16419d097f2c328846c`, **201 entries**
- `cargo horizon-mod check`: exit 0 — native-mod,
  `native-1/0b14f8ac…/e59da909…`, for 26.3
- `fits --build 0b14f8ac…`: exit 0 — **`0b14f8a  made for`**
- `fits --build 0a875da91…`: **blocked by the same outage** — `game build
  0a875da91dbb0fdcb7ba8c42c11341aa229af51a has no signed SDK (release
  sdk-0a875da91dbb0fdcb7ba8c42c11341aa229af51a): … SHA256SUMS: status code 404`.
  No local `build-data` cache exists for that build, so no cross-build comparison
  can be made offline; the first line is the one the package gate accepts.
- `python3 ports/tools/verify-sdk-package.py betterdungeons` → **1/1** (`package-gate-final.log`)
- `python3 ports/tools/check-e2e-logs.py betterdungeons-e2e --strict` →
  `logs=4 ok=4 missing-exit=0 bad-exit=0`

### Blocked game leg — verbatim

`launcher-game.sh build betterdungeons` (the tool's current pin is `0a875da`, so
it first refuses this port's `0b14f8a` manifest) and the campaign's original
launcher 0.2.78 building directly at the Nov 18 nightly both reach the same
campaign-wide outage:

```
Checking 1 mod
Getting the mod tools for the Nov 18 update: 0 of 100 MB
error: The mod tools for the Nov 18 update were refused: missing SDK assets: runtime-x86_64-unknown-linux-gnu.tar.xz
```

`gate-oldlauncher-build.log`; the direct wrapper refusal is in `gate-build.log`.
`ARCHITECTURE.md` §0 and `var/autopilot/SDK-OUTAGE.md` confirm the cached runtime
tarball is a saved HTTP error body and that no valid copy exists on disk; the
partial offline repair is only for the Nov 20 pin. The fail-capable harness is
written (`tools/e2e-new.sh`: two places, four block assertions each, an unmodded
control and `SELFTEST=1`) but its green/control/selftest legs are **unrun**.

### Parity coverage

| family | status | proof |
|---|---|---|
| `small_dungeon` | tested | slice 1 in-game `PASS` + `EXIT:0`, control/`SELFTEST` `EXIT:1` |
| `skeleton_dungeon` | carried — game green **blocked** | 59 templates, 10 pools, 1 rule chain, 2 loot tables; red in-game leg recorded; `carry_new.py --check` green |
| `zombie_dungeon` | carried — game green **blocked** | 69 templates, 17 pools, 2 rule chains, 3 loot tables; same harness, unrun |
| `small_nether_dungeon` | tested | slice 3 below: own `StructureType` at `11cd443`, `place structure` → 2082 nether bricks in game, control/`SELFTEST=structure` as required |
| `spider_dungeon` | not ported | own Java `StructureType` with hand-written pieces and no templates; the next slice (below) |
| aggregate `better_dungeons` tag, 2 biome modifiers | not ported | gap 2, separate feature |
| config file / toggles | not ported | gap 3, defaults compiled in |

## Next slice

**Family:** `spider_dungeon` (gap 1's last structure) as the port's **third own
StructureType** — its definition names `betterdungeons:spider_dungeon`, which no data
route can express, and its pieces are hand-written Java (`world/structure/
spider_dungeon/piece/*.java` in the upstream clone) with **no `.nbt` templates** in the
jar, so this slice generates piece geometry in Rust rather than carrying templates.
**Exact gap line:** gap 1, "`skeleton_dungeon`, `zombie_dungeon`,
`small_nether_dungeon` and `spider_dungeon` are not carried … a later slice with its
own `StructureTypes`." **Why it fits the tier:** `tier data` with a deep native code
half, exactly slices 1 and 3's shape. **In-game assertion:** after
`ctl command "place structure betterdungeons:spider_dungeon 0 64 0"`,
`ctl find-block cobweb 48 | jq .count` must go 0 → ≥ 1 (threshold to be pinned from
the piece code at dispatch, with the unmodded control answering `There is no structure
with type "betterdungeons:spider_dungeon"` with 0); gate first on the pieces' block
palette in the upstream source.

## Slice 3 gate — `small_nether_dungeon` own StructureType (2026-11-25)

**Status: `blocked(in-game-green: launcher-sdk-assets)`.** Gate-only report; no package was
built or changed, no version bumped, nothing added to `held-for-upstream.txt`, no registry/PR
call. The delivered 0.2.2 held candidate is untouched. Full evidence:
`ports/_shared/evidence/betterdungeons/slice3-gate.md`.

- **SDK surface at `0b14f8a` — GREEN.** `surface.json` stamps `StructureType`, `PieceContext`,
  `StructurePiece`, `StructuresRegistrar`, `register_structure_type`, `find_generation_point`,
  `load_piece`, `post_process`, `FoundStructure`; `parts/structures.rs:19` quotes
  `fn register_structure_type<T: StructureType>(&mut self, name: &str, ty: T)`; the
  `PieceContext` methods slice 1 used are all present. Not the blocker.
- **Family is in the jar — GREEN.** `worldgen/structure/small_nether_dungeon.json` names
  `"type": "betterdungeons:small_nether_dungeon"` (mod-owned, not data-expressible); 83
  templates, 4 pools, 5 processor lists, plus structure set, biome tag and loot table. The
  brief's 89/12 count is corrected to the artefact's measurement.
- **Native build route — BLOCKED, verbatim (today's logs):**
  `launcher-game.sh` — `pins horizon 0b14f8acfd97fa2c750e42795249dcc981178ca4, the launcher's
  Nightly is 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` + `EXIT:5` (`gate-build.log`).
  Launcher 0.2.78 at the Nov 18 nightly — `Getting the mod tools for the Nov 18 update: 0 of 100
  MB` / `error: … missing SDK assets: runtime-x86_64-unknown-linux-gnu.tar.xz` + `EXIT:1`
  (`gate-oldlauncher-build.log`). No `runtime-*.tar.xz` exists anywhere in the cache; the
  partial offline repair covers only the Nov 20 (`0a875da`) pin. `SDK-OUTAGE.md` forbids
  retrying the build, so the fail-capable harness was not shipped and no game proof is claimed.

## Slice 3 implemented — `small_nether_dungeon` at `11cd443` (0.2.3)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

The slice-3 gate's blocker is gone at the campaign pin: Horizon
`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` + mixins `e59da909…`. The port was re-cut
first (`ports/tools/repin-port.sh betterdungeons --bump patch --apply`, dry-run shown,
evidence `repin-apply.log`): manifest `0.2.2 → 0.2.3`, `[native] horizon` →
`11cd443…`, SDK staged from `ports/_shared/sdk/11cd443/`.

### Gate (re-run at `11cd443`, before any code)

- **SDK surface — GREEN.** `ports/_shared/sdk/11cd443/crates/horizon-mod-vocab/src/world/structure_type.rs`
  stamps `StructureType` (`find_generation_point`, `load_piece`, `after_place`),
  `StructurePiece`, `PieceContext`, `GenerationContext`, `StructureRandom`,
  `FoundStructure`; `parts/structures.rs:19` quotes
  `pub fn register_structure_type<T: crate::StructureType>(&mut self, name: &str, ty: T)`;
  `surface.json` contains `register_structure_type`/`StructureType`.
- **Placement semantics.** Upstream `SmallNetherDungeonStructure.findGenerationPoint`
  (clone at `ports/_shared/upstream/betterdungeons`, HEAD `631719b` v6.1.1; behaviour
  read, no code copied) is the same jigsaw assembly as slice 1 via
  `YungJigsawManager.assembleJigsawStructure`, with the jar definition's
  `start_pool`/`start_jigsaw_name`/`size` 10/`start_height` uniform absolute 35..100/
  `max_distance_from_center` 80 — so slice 1's `runtime::assemble` carries it once
  `config_supported` accepts the nether definition. Its `enabled` gate is **not**
  reproduced (compiled-in defaults, the slice-1 precedent; deviations below).

### TDD

RED first (`evidence/betterdungeons/red-nether.log`, 2 failed / 28 filtered):
`a_small_nether_dungeon_assembles_from_its_start_pool`
(`unsupported: config (start_pool betterdungeons:small_nether_dungeon, …)`) and
`a_nether_shell_decorates_its_lava_stairs_and_leg_markers`
(`UnknownTemplate("…/shells/nether_shell_9x9")`). GREEN after implementation:
**30 passed** (`unit-green.log`, `repin-11cd443/ladder-check.log`).

### What changed

- **Generator** (`tools/gen_tables.py`): the nether family merges into the same
  generated tables — 99 templates (16 + 83), 6 pools (2 + start pool + `2x1`/`2x2`/`3x2`),
  9 processor lists (4 + 5), `pools::NETHER_STRUCTURE`, per-block chest/barrel loot on
  `Block.loot` (+ `LOOT_TABLES`, replacing the single-table `CHEST_LOOT`/`BARREL_LOOT`
  constants), wall/fence connection-property rotations (`north`/`south`/`east`/`west`
  names turn, `up` unchanged), and the nether chains' explicit states (bare
  `iron_chain` for the property-less rule output). `gen_tables.py --check` green.
- **Runtime** (`src/runtime.rs`): `config_supported` accepts either carried definition;
  new processor kinds from the upstream behaviours — `KIND_LAVA_BLOCK` (13: orange wool
  → lava), `KIND_ENTRANCE_STAIRS` (14: brick stairs → nether bricks plus a
  nether-brick-stair step at `pos + facing` with the opposite facing),
  `KIND_NETHER_LEG` (15: orange terracotta → nether bricks with a nether-brick column
  below), `KIND_NETHER_HEAD` (16: a skull stays only when its draw is ≤ 0.167);
  `Banner` gains `WitherSkeleton` ("Banner of Decay"), `ZombifiedPiglin`
  ("Banner of Pork", pink wall banner) and `Blaze` ("Banner of Rage") with the
  upstream patterns/colours; banner cap 2 and keep-chance 0.1 are the jar's
  `smallNetherDungeons.bannerMaxCount` default and processor draw.
- **Glue** (`src/support.rs`): registers the second type
  `betterdungeons:small_nether_dungeon` (`register_structure_type("small_nether_dungeon", …)`,
  the jar definition's `type` verbatim); pieces share slice 1's saved-piece shape and
  loader; each type refuses a config naming the other family's start pool.
- **Carry** (`tools/carry.py`): 83 nether templates, the structure definition
  (verbatim — its `type` is the registered id), structure set, biome tag and
  `chests/common` loot table packaged; the 4 pools and 5 processor lists go to
  `carry-work/jar/` evidence like slice 1's (custom processor types the engine
  refuses as data). `carry.py --check`: 124 files (99 templates, 25 others).

### Deviations (recorded, as slice 1 records its own)

- The mod config's `enabled = false` default for small nether dungeons and its
  toggles (`witherSkeletonsDropWitherSkulls`, `blazesDropBlazeRods`, both default
  true) are compiled in as on: drops are preserved by doing nothing, but the wither
  skeleton spawner's netherite armour / stone sword loadout is **not** reproduced.
- `small_nether_dungeons.json`'s `exclusion_zone` against `minecraft:nether_complexes`
  is carried in the packaged JSON but not modelled in `pools::NETHER_STRUCTURE`
  (salt/spacing/separation only, as slice 1).
- Head removal writes `cave_air` (this port's processor convention); Java writes `air`.

### Verification

Ladder (`tools/check.sh` in one slot lease, evidence `repin-11cd443/ladder-check.log`):
`cargo test --offline` **30 passed**; `cargo clippy --offline --all-targets -- -D warnings`
clean; `cargo fmt --check` clean; `cargo horizon-mod build` → package;
`cargo horizon-mod check` exit 0 (`native-1/11cd4438…/e59da909…`, for 26.3);
`cargo horizon-mod fits --build 11cd443…` → **`11cd443  made for`** (with
`HORIZON_SDK_BASE=ports/_shared/sdk/11cd443/channel`; the retired-pin lines are gone);
`tools/check_content.py --check` → `CONTENT CHECK:PASS` (293 carried files, 219 states).
Note: the first remote ladder run failed `carry_new.py`'s gzip oracle comparison
(remote zlib bytes differ from the manifest's) and the stale per-port `target/` from
the old SDK broke the first local test compile; both were environmental, cleared by
the per-port target cleanup, and the recorded run is the clean local one.

Package: `betterdungeons.hmod`, **379,865 B**, SHA-256
`a4db1e495303dbfd868c72b0dc98faa3d61adc1d98e29979c7240d9cfb795fb5` (built twice,
byte-identical), version `0.2.3`.

In game at `11cd443` (`tools/e2e-nether.sh`, evidence `betterdungeons-e2e/e2e-nether.log`):

| | before | after `place structure betterdungeons:small_nether_dungeon 0 64 0` |
|---|---:|---:|
| `nether_bricks` | 0 | **2082** |
| `nether_brick_stairs` | — | **57** |
| `spawner` (entity `minecraft:blaze`) | 0 | **1** |
| `chest` (`betterdungeons:small_nether_dungeon/chests/common`) | 0 | **1** |
| `orange_wool` (lava markers) | — | **0** |

Control (same Nightly, no package): `There is no structure with type
"betterdungeons:small_nether_dungeon"`, 0 nether bricks. `SELFTEST=structure`:
`FAIL: SELFTEST: the nether dungeon is in the box, so the assertion is alive` +
`E2E EXIT:1` (`e2e-nether-selftest.log`). The small-dungeon leg was re-run at the
pin as regression: identical counts to slice 1 (20 stone bricks, 4 polished
andesite, 107 mossy cobblestone, 331 cave air, skeleton spawner), `PASS` +
`E2E EXIT:0`. Headless legs: no screenshot oracle is claimed.
`check-e2e-logs.py betterdungeons-e2e --strict` → `logs=6 ok=6`; gate evidence in
`ports/_shared/evidence/betterdungeons/repin-11cd443/`.

### Coverage after this slice

| family | status | proof |
|---|---|---|
| `small_dungeon` | tested | in-game `PASS` + `EXIT:0` at `11cd443` (above), control/`SELFTEST` `EXIT:1` |
| `skeleton_dungeon`, `zombie_dungeon` | carried — game green still pending | slice 2 record above; the harness exists (`tools/e2e-new.sh`) but its green legs remain unrun |
| `small_nether_dungeon` | tested | this section: 2082 nether bricks, blaze spawner, common chest, control + `SELFTEST=structure` |
| `spider_dungeon` | not ported | next slice (above): hand-written pieces, no templates |
| aggregate `better_dungeons` tag, 2 biome modifiers | not ported | gap 2, separate feature |
| config file / toggles | not ported | gap 3; slice-3 deviations recorded above |

## Slice 4 — `spider_dungeon` third own StructureType (0.2.4)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices, rust-port

Pin: Horizon `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` + mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`. This closes gap 1's last structure:
the jar's `spider_dungeon` definition names `betterdungeons:spider_dungeon`, a
mod-owned Java type no data route can express, and its pieces are hand-written
Java with no `.nbt` templates — so this slice generates the geometry in Rust.

### Piece code read first, and the threshold pinned from it

Read from the jar (5.1.4 classes, same `COBWEB_SELECTOR`/`COBWEB` symbols) and
the upstream clone (`SpiderDungeonStructure`, `SpiderDungeonPiece`,
`SpiderDungeonBigTunnelPiece`, `SpiderDungeonSmallTunnelPiece`,
`SpiderDungeonNestPiece`, `SpiderDungeonEggRoomPiece`; behaviour read, no code
copied):

- `SpiderDungeonStructure.findGenerationPoint`: start at the chunk's middle
  block, `start_height` uniform absolute 70..=71 from the definition; the first
  piece is a big tunnel.
- Big tunnel: `LENGTH` 30 ellipsoid steps, radii 2→2.5 lerp, pitch drawn
  `clamp(-π·u, -2.6, -0.6)` with the (-2.2, -1.0) band remapped to -2.2; at
  depth 0 it chains a second big tunnel, then 3 guaranteed small tunnels, a
  fourth at 50% (else a second extra big tunnel at depth 0), and a nest at its
  end.
- Small tunnel: 30 steps, radii x/z 1→1.5, y 2; an egg room at its end at 80%.
- Nest: radii x/z 6..10, y 4..6; carve to cave air, cobblestone shell at +1.2
  radii (80% draw on air cells), a wool column up its centre, wool cocoon
  sphere r=2 @0.5 into air, five guaranteed wool cells, a **cobweb sphere r=3
  @0.5 into air**, and a cave spider spawner at centre+1.
- Egg room: radii 2..3 each; wool sphere r=2 @0.5 (all cells), six guaranteed
  wool cells around the chest position, a **cobweb sphere r=2 @0.4 into air**,
  then a chest at 60% (`spider_dungeon/chests/egg_room`) else a spider spawner.
- `decorateCave`: every carved cell draws 15%; beside an occluding neighbour
  and not blacklisted it becomes cobweb. Blacklist: diamond block, white wool,
  spawner, chest, six leaf kinds, short/tall grass. Nothing carves above the
  column's `WORLD_SURFACE_WG` height.

**Threshold derivation.** The nest cobweb sphere's integer candidates
(x²+y²+z² < 9) number **93**; at chance 0.5 into carved air, less the cells
the wool sphere and guaranteed wool took, the expectation is ~37 cobwebs from
the first nest alone, before rim cobwebs and any egg room in range. The e2e
asserts **≥ 10** — a floor far under that nest-only expectation, and above
anything a stray mineshaft web could fake after the harness clears the box.

### TDD

RED first (`ports/_shared/evidence/betterdungeons/spider/red.log`: 7 failed /
2 vacuous-passed of 9, against empty stubs) — graph shape, pitch band,
determinism, nest spawner + cobweb floor, egg-room guaranteed wool and
chest/spawner branch, start-height gate. GREEN after implementation: **41
passed** (30 slice-1/3 + 9 spider + 2 support round-trips). One test bound was
corrected against the code during green: the first tunnel's shell range
legitimately reaches y=72, one cell past its top radius.

### What changed

- **New pure module `src/spider.rs`**: the `addChildren` graph (pitch draw and
  remap, yaw walk with decaying modifier, chained big tunnel, 3+1 small
  tunnels/nest, 80% egg rooms), ellipsoid carve + cobblestone shell with the
  jar's blacklist, surface clamp, air/fluid/solid shell tests through an
  in-piece overlay (a sphere sees the air the carve just made, as the jar's
  sequential writes do), wool/cobweb spheres with the jar's chances,
  guaranteed wool, nest cave-spider spawner, egg-room 60% chest / spider
  spawner, and `decorateCave`'s 15% rim cobwebs. `runtime::World` gains a
  default `surface()` method; the glue answers it with
  `height(WorldSurfaceWg)`.
- **Glue `src/support.rs`**: registers `betterdungeons:spider_dungeon` through
  the stamped `register_structure_type`; requests the six spider block keys
  (adding `cobweb` and `white_wool`, which no template names); gates the
  config on the carried `start_height` uniform 70..=71 and refuses anything
  else; pieces save kind/start/end/pitch/yaw list/radii/depth/seed beside the
  engine's `BB` and load back through `load_piece`; chest and spawner payloads
  reuse slice 1's NBT shapes (`spider::EGG_LOOT`, `minecraft:spider` /
  `minecraft:cave_spider`).
- **Carry (`tools/carry.py`)**: the spider structure definition (verbatim — its
  `type` is the registered id), structure set (salt 596523129, spacing 44,
  separation 22), biome tag and egg-room loot table packaged; 128 files total
  (99 templates, 29 others). `tools/check_content.py` gains the spider shape
  and biome-tag checks. `gen_tables.py` is untouched: this family has no
  templates or pools to generate.
- **Readout**: `/betterdungeons status` names all three types and prints the
  spider sample (28 pieces for seed 20261105 at (8, 70, 8)).

### Deviations (recorded, as slices 1 and 3 record theirs)

- Whole-piece generation clipped per chunk, instead of the jar's per-chunk
  carving mask and per-chunk decoration stream: the jar restarts both per
  chunk; this port computes one placement list per piece. Distribution is the
  jar's, the exact per-chunk draw order is not (the slice-1 precedent).
- `canOcclude` is answered by `solid_render`; the fluid test is by block name
  (`minecraft:water` / `minecraft:lava`); `Mth.sin` is `f32::sin`.
- The decoration stream is this port's `SplitMix` seeded from the structure
  seed and piece start, where the jar reseeds a `LegacyRandomSource` per
  piece. Cobweb counts therefore vary slightly with world-read timing across
  legs (515 and 494 measured) while the shell/wool counts held identical.
- `DEBUG_MODE` diamond markers are not reproduced (the jar's default is off).
- `spawn_overrides` (spider/cave-spider packs) are carried in the packaged
  definition but not modelled, as slice 1 records for its own definition; the
  mod config's toggles stay compiled in (gap 3).

### Verification

Ladder (`tools/check.sh`, one build-slot lease, remote; evidence
`spider/ladder-remote-check.log`): `cargo test` **41 passed**; clippy
`-D warnings` clean; `cargo fmt --check` clean; `cargo horizon-mod build`;
`check` exit 0 (`native-1/11cd4438…/e59da909…`, for 26.3); `fits` →
**`11cd443  made for`** (`HORIZON_SDK_BASE=…/sdk/11cd443/channel`). The remote
run's `check_content.py` failed only on slice 2's known remote-zlib oracle
drift (`stair2_3.nbt`, the slice-3 environmental note); the same check locally
is `CONTENT CHECK:PASS` (297 carried files, 219 states;
`spider/content-local.log`). Package built twice, byte-identical.

Package: `betterdungeons.hmod`, **393,152 B**, SHA-256
`b972a24376b12ea791d0b2db1ffeb9f124f378126ee34e4cf16a480fb21c49f7`, version
`0.2.4`. Not published (dispatch ruling); LGPL-3.0-only makes it publishable
with this source when a maintainer stages it.

In game at `11cd443` (`tools/e2e-spider.sh`, evidence
`betterdungeons-e2e/e2e-spider.log`; launcher build `spider/launcher-build.log`):

| | before | after `place structure betterdungeons:spider_dungeon 0 64 0` |
|---|---:|---:|
| `cobweb` | 0 | **515** (≥ 10 pinned above) |
| `cobblestone` | — | **4314** |
| `spawner` | — | **7** |
| `white_wool` | — | **224** |

The nearest cobweb at `1 57 10` reads back through `ctl block` as
`{"block":"minecraft:cobweb",...}`. Control (same Nightly, no package):
`There is no structure with type "betterdungeons:spider_dungeon"`, 0 cobwebs
after the same clearing pass. `SELFTEST=structure`: **FAIL + E2E EXIT:1**
(`e2e-spider-selftest.log`, 494 cobwebs in that draw). Regressions at the pin:
slice-1 leg identical counts (20/4/107/331, skeleton spawner, 2 chests),
`PASS` + `E2E EXIT:0`; slice-3 leg identical (2082 nether bricks, blaze
spawner), `PASS` + `E2E EXIT:0`. Headless legs: no screenshot oracle is
claimed. Pre-existing cobwebs were 0 in both spider legs; the harness clears
them one found block at a time so the baseline stays literal if a mineshaft
is ever in the box.

### Coverage after this slice

| family | status | proof |
|---|---|---|
| `small_dungeon` | tested | slice-1 leg re-run at `11cd443` on 0.2.4: `PASS` + `EXIT:0`, control/`SELFTEST` `EXIT:1` |
| `skeleton_dungeon` | tested | slice 5 below: depth counts 1253 stone bricks, 460 mossy, 8 spawners, 12 chests, control/`SELFTEST` `EXIT:1` |
| `zombie_dungeon` | tested | slice 5 below: mossy delta +4207, 22 spawners, 29 chests, control/`SELFTEST` `EXIT:1` |
| `small_nether_dungeon` | tested | slice-3 leg re-run on 0.2.4: 2082 nether bricks, `PASS` + `EXIT:0` |
| `spider_dungeon` | tested | this section: cobweb 0 → 515 (≥10 pinned from the r=3 sphere's 93 candidates), `ctl block` readback, control refusal, `SELFTEST=structure` `EXIT:1` |
| aggregate `better_dungeons` tag, 2 biome modifiers | not ported | gap 2, separate feature |
| config file / toggles | not ported | gap 3; defaults compiled in, slice deviations above |

## Slice 5 — skeleton/zombie in-game legs at `11cd443` (evidence only, package unchanged)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Pin: Horizon `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` + mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`. This slice proves slice 2's carried
data-route structures in game via the existing `tools/e2e-new.sh`. **No port
bytes changed**: the ladder rebuilt `betterdungeons.hmod` byte-identical
(393,152 B, SHA-256 `b972a24376b12ea791d0b2db1ffeb9f124f378126ee34e4cf16a480fb21c49f7`,
version 0.2.4 unchanged, no bump — an evidence-only slice; the proof is the
deliverable). LGPL-3.0-only: publishable with this source; nothing published
by this slice (the orchestrator appends to PR #1926).

### Thresholds pinned per structure (from the delivered package, not copied)

Both start pools have exactly one element (weight 1), so the start template's
palette is guaranteed on every generation
(`evidence/betterdungeons/skeleton-zombie/thresholds.log`):

| | skeleton (`skeleton_shell` 31×13×31) | zombie (`zombie_start` 25×8×17) |
|---|---|---|
| stone_bricks in start | 436 (rules weather ~50% away) | **0 — and 0 in all 69 family templates** |
| mossy signature | mossy_stone_bricks ≥ 1 (0.2 rule on 436) | mossy_cobblestone **delta** ≥ 50 (425 in start; rules convert 35–65%; delta because the (200,0) site has 266 natural mossy-cobble terrain blocks, measured) |
| cobblestone | — | ≥ 50 absolute (295 in start + conversions; measured 10,605) |
| smooth_stone | — | ≥ 8 (161 in start, no rule touches it) |
| cave_air | ≥ 8 (8,194 air → cave_air rule) | ≥ 8 (1,542 air → cave_air rule) |
| spawner / chest | ≥ 1 / ≥ 1 (not in the shell; every `stair1` template carries a spawner and the chain reaches chests) | ≥ 1 / ≥ 1 (exactly 1 of each in the start piece itself) |

### Harness defects found and fixed in `tools/e2e-new.sh` (the port needed none)

1. **Counting from the surface misses the skeleton dungeon entirely.** The
   engine places a `/place structure` start at its sampled `start_height`
   (pin engine `start.rs`: `generate` uses `[chunk.x*16, height, chunk.z*16]`),
   not at the `/place` y. Skeleton draws uniform absolute −50..−30 (measured
   anchor ≈ −46, shell floor −49); zombie draws 50..51. `find-block` searches
   a 3D radius around the player, so from y=64 the skeleton shell counts 0
   (measured first run: `place` replied `Generated structure` with every
   count 0 — the slice-1 trap "the command's message is not the proof").
   The leg now game-`tp`s the player to the anchor depth after the place and
   asserts it arrived (`player.position[1] < 0`); `ctl tp` does not stick
   underground (measured: player stays at y=61), the game `tp` does.
2. **Zombie before-count.** The (200,0) site has natural mossy cobblestone
   (266 measured before the place), so the zombie signature is a
   before→after delta instead of an absolute 0-baseline (and the skeleton
   stone_bricks ≥8 assertion from the slice-4 next-slice text would be false
   for zombie: its family has zero stone bricks).
3. Defaults moved from the retired `0b14f8a` cache to the `11cd443` export,
   and `SELFTEST=1` now writes `e2e-new-selftest.log` instead of overwriting
   the green leg's log. The unmodded control now also refuses zombie
   explicitly (reply + 0 mossy cobblestone).

### Measured in game at `11cd443` (`tools/e2e-new.sh`, evidence `betterdungeons-e2e/e2e-new.log`)

| | before | after `place structure … 0 64 0` / `200 64 0` |
|---|---:|---|
| skeleton `stone_bricks` | 0 | **1253** (≥8) |
| skeleton `mossy_stone_bricks` | — | **460** (≥1) |
| skeleton `cave_air` (from depth; includes natural cave air in the radius) | — | **27337** (≥8) |
| skeleton `spawner` / `chest` | — | **8 / 12** (≥1), nearest chest loot `"betterdungeons:skeleton_dungeon/chests/common"` |
| zombie `mossy_cobblestone` | 266 | **4473** (delta **+4207**, ≥50) |
| zombie `cobblestone` / `smooth_stone` | — | **10605 / 1734** (≥50 / ≥8) |
| zombie `cave_air` | — | **12826** (≥8) |
| zombie `spawner` / `chest` | — | **22 / 29** (≥1), nearest chest loot `"betterdungeons:zombie_dungeon/chests/common"` |

Control (same Nightly, no package): `There is no structure with type
"betterdungeons:skeleton_dungeon"` with 0 stone bricks, and the same refusal
for `zombie_dungeon` with 0 mossy cobblestone. `SELFTEST=1`:
`FAIL: SELFTEST: betterdungeons:skeleton_dungeon is in the box (stone_bricks delta=1253)` +
`E2E EXIT:1` (`e2e-new-selftest.log`). Regressions at the pin on the same
package: slice-1 leg identical counts (20/4/107/331, skeleton spawner, 2
chests) `PASS` + `E2E EXIT:0`; slice-3 leg identical (2082 nether bricks,
blaze spawner) `PASS` + `E2E EXIT:0`; spider leg `PASS` + `E2E EXIT:0` (494
cobwebs this draw). Headless legs: no screenshot oracle is claimed.

Spawner readbacks measured the slice-2 known deviation in game: both
structures' nearest spawners carry `{entity: {id: "minecraft:pig"}}` — the
template placeholder the dropped Java spawner processors replaced (slice 2
records the dropped custom processors; the next slice below). The skeleton
`cave_air` count from depth includes natural cave air in the 48-radius, so
the load-bearing signature there is stone_bricks/mossy_stone_bricks (0 in
terrain, measured before-count 0).

### Verification

Ladder (`tools/check.sh` via `build-slot.sh`, remote; evidence
`skeleton-zombie/ladder.log`): `cargo test` **41 passed**; clippy
`-D warnings` clean; `cargo fmt --check` clean; `cargo horizon-mod build`;
`check` exit 0 (`native-1/11cd4438…/e59da909…`, for 26.3); `fits` →
**`11cd443  made for`**; package rebuilt byte-identical (sha above). The
remote `check_content.py` failed only on slice 2's known remote-zlib oracle
drift (`stair2_3.nbt`, the slice-4 environmental note); locally it is
`CONTENT CHECK:PASS` (297 carried files, 219 states;
`skeleton-zombie/content-local.log`). Game rebuilt by
`launcher-game.sh build` → `native-11cd443-11cba5bd6f6e` (same tag as
slice 4, deterministic from the unchanged package).

### Coverage after this slice

| family | status | proof |
|---|---|---|
| `small_dungeon` | tested | slice-1 leg re-run at `11cd443` on 0.2.4: `PASS` + `EXIT:0` |
| `skeleton_dungeon` | tested | this section: 1253 stone bricks from depth, family chest loot, control refusal, `SELFTEST=1` `EXIT:1` |
| `zombie_dungeon` | tested | this section: mossy delta +4207, family chest loot, control refusal, `SELFTEST=1` `EXIT:1` |
| `small_nether_dungeon` | tested | slice-3 leg re-run on 0.2.4: 2082 nether bricks, `PASS` + `EXIT:0` |
| `spider_dungeon` | tested | slice-4 leg re-run on 0.2.4: 494 cobwebs, `PASS` + `EXIT:0` |
| aggregate `better_dungeons` tag, 2 biome modifiers | not ported | gap 2, separate feature |
| config file / toggles | not ported | gap 3; defaults compiled in |
| skeleton/zombie Java processors (spawner species, glass markers, caps) | not ported (carried data route) | slice 2 record; measured pig-placeholder spawners this slice — next slice below |

## Slice 6 — skeleton/zombie processor fidelity: fourth and fifth own `StructureType`s (0.2.5)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Pin: Horizon `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` + mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`. Class `content`, tier `data` with
the deep native half (slices 1/3/4 precedent). LGPL-3.0-only. Package
**0.2.5**: `betterdungeons.hmod` 524,880 B, SHA-256
`3875a490221eec288165d9e45227f2f47970589f9bd32cd21ed40da3811dfbf1` (rebuilt
byte-identical by the final ladder). Publishable yes (LGPL-3.0-only with
source); nothing published by this slice (orchestrator appends to PR #1926).

Upstream read (behaviour only, no code copied): clone
`ports/_shared/upstream/betterdungeons` at `631719bfeca523773c01e10016b3361567c44a25`,
`Common/src/main/java/com/yungnickyoung/minecraft/betterdungeons/world/processor/`.

### Processor inventory (jar processor lists → pin surface)

Skeleton list `worldgen/processor_list/skeleton_dungeon/skeleton_dungeon.json`
(7 processors) and zombie lists `zombie_dungeon.json` (11) +
`zombie_dungeon_cubby.json` (8). Each part: expressible in the port's
`runtime::decorate` chain over the `World` trait, or `blocked(<symbol>)`.

| processor (jar id) | upstream file:line | port |
|---|---|---|
| `skeleton_mob_spawner_processor` | `skeleton_dungeon/SkeletonMobSpawnerProcessor.java:30`, `:41-51` (SpawnData `minecraft:skeleton`, range 18, maxNearby 8, maxSpawnDelay 650) | `KIND_SKELETON_SPAWNER` (`runtime.rs:1432`); glue NBT in `support.rs` keeps those tuned ranges |
| `zombie_mob_spawner_processor` | `zombie_dungeon/ZombieMobSpawnerProcessor.java:30`, `:41-49` (SpawnData `minecraft:zombie`, maxNearby 8) | `KIND_ZOMBIE_SPAWNER` (`runtime.rs:1440`) |
| `zombie_tombstone_spawner_processor` | `zombie_dungeon/ZombieTombstoneSpawnerProcessor.java:30`, `:41` black glass → `:44` skeleton + iron-sword hand item | `KIND_TOMBSTONE_SPAWNER` (`runtime.rs:1448`) |
| `skeleton_dungeon_ruined_stone_bricks_processor` | `skeleton_dungeon/RuinedStoneBrickProcessor.java:26`, `:44` yellow glass | `KIND_RUINED_BRICKS` (`runtime.rs:1460`) |
| `skeleton_dungeon_leg_processor` | `skeleton_dungeon/SkeletonDungeonLegProcessor.java:28`, `:42` blue glass, `:56` chunk `setBlockState` cobble selector | `KIND_SKELETON_LEG` (`runtime.rs:1461`) |
| `zombie_dungeon_leg_processor` | `zombie_dungeon/ZombieDungeonLegProcessor.java:31` (`ISafeWorldModifier`), `:45` magenta glass, `:67` chunk `setBlockState` | `KIND_ZOMBIE_LEG` (`runtime.rs:1520`) |
| `zombie_dungeon_flower_pot_processor` | `zombie_dungeon/ZombieDungeonFlowerPotProcessor.java:20` | `KIND_FLOWER_POT` (`runtime.rs:1462`) |
| `zombie_dungeon_stair_processor` | `zombie_dungeon/ZombieDungeonStairProcessor.java:24` | `KIND_ZOMBIE_STAIR` (`runtime.rs:1486`) |
| `zombie_dungeon_cubby_processor` | `zombie_dungeon/ZombieDungeonCubbyProcessor.java:27` | `KIND_CUBBY` (`runtime.rs:1487`) |
| `zombie_rot_processor` | `zombie_dungeon/ZombieRotProcessor.java:20` | `KIND_ROT` (`runtime.rs:1488`) |
| `zombie_main_stairs_processor` | `zombie_dungeon/ZombieMainStairsProcessor.java:33` (`ISafeWorldModifier`), `:55` warped-stairs marker, writes a surface staircase **outside the piece** | `blocked(PieceContext::set_block outside chunk_box)` — pin `structure_type.rs:292-307` (`chunk_box` at `:292`, `set_block` dropped silently outside it at `:305-307`). Marker becomes cave air, the same fallback Java takes when the surface is unreachable (`ZombieMainStairsProcessor.java:72`); recorded deviation, `runtime.rs:1505-1519` |
| `head_processor` | `processor/HeadProcessor.java:19` | `KIND_HEAD` (slices 1/3 reuse) |
| `nether_block_processor` | `processor/NetherBlockProcessor.java:20` | `KIND_NETHER_BLOCK` (slices 1/3 reuse) |
| `candle_processor` | `processor/CandleProcessor.java:24` | `KIND_CANDLE` (selector semantics per yungsapi `BlockStateRandomizer`: cumulative entries in add order, leftover to the default) |
| `minecraft:rule` | jar processor-list JSON | `KIND_RULE` (carried chains, slice 2) |

Glue: `support.rs:75-76` registers `betterdungeons:skeleton_dungeon` and
`betterdungeons:zombie_dungeon` cloning the slice-1/3 shape; packaged
structure definitions name the registered types (only `type` rewritten, via
`tools/carry_new.py`). `tools/gen_tables.py` remains the only jar→Rust
bridge and aborts on anything it cannot carry (new roots: skeleton 59
templates, zombie 69; 11 + 18 pools; `brewing_stand`/`campfire` payloads;
jigsaw `final_state` properties; spawner-final connectors).

### TDD red → green

Red (`evidence/betterdungeons/processors/red.log`): 41 passed, **7 failed** —
`skeleton_spawners_carry_skeletons_not_the_pig_placeholder`,
`zombie_spawners_carry_zombies_not_the_pig_placeholder`,
`a_skeleton_dungeon_assembles_from_its_start_pool`,
`a_zombie_dungeon_assembles_from_its_start_pool`,
`the_skeleton_markers_do_not_survive_decoration`,
`the_zombie_markers_do_not_survive_decoration`,
`a_tombstone_pieces_black_glass_becomes_a_spawner`.
Green: **50 unit tests passed** (final ladder, below).

### Measured in game at `11cd443` on delivered 0.2.5 bytes (`tools/e2e-new.sh`)

- skeleton: stone_bricks **615** (≥8 slice-5 threshold), mossy_stone_bricks
  **498** (≥1), spawners **5**, chests **4**, nearest chest loot
  `"betterdungeons:skeleton_dungeon/chests/common"`. Nearest spawner readback
  verbatim: `11, -41, -12 has the following block data: {entity: {id: "minecraft:skeleton"}}` — pig gone.
- zombie: mossy_cobblestone 29 → **2898** (delta **+2869** ≥50), cobblestone
  **6687** (≥50), smooth_stone **1551** (≥8), spawners **21**, chests **18**,
  nearest chest loot `"betterdungeons:zombie_dungeon/chests/common"`.
  Nearest spawner verbatim: `192, 47, 0 has the following block data: {entity: {id: "minecraft:zombie"}}`.
- Control (same Nightly, no package): `There is no structure with type
  "betterdungeons:skeleton_dungeon"` + 0 stone bricks; same refusal for
  `zombie_dungeon` + 0 mossy cobblestone.
- `SELFTEST=1`: `FAIL: SELFTEST: betterdungeons:skeleton_dungeon is in the
  box (stone_bricks delta=615), so the assertion is alive` + `E2E EXIT:1`.
- Regressions on 0.2.5, identical counts: slice-1 small `PASS` + `EXIT:0`
  (20/4/107/331, skeleton spawner, 2 chests, its `SELFTEST` `EXIT:1`);
  slice-3 nether `PASS` + `EXIT:0` (2082 nether bricks, `EXIT:1` selftest);
  spider `PASS` + `EXIT:0` (494 cobwebs; selftest re-run this slice:
  `FAIL` + `EXIT:1`, 494 cobwebs). Headless legs: no screenshot oracle claimed.
- Canonical logs land in `ports/_shared/evidence/betterdungeons-e2e/`
  (`e2e-new.log`, `e2e-new-selftest.log`, `e2e-launcher.log`,
  `e2e-launcher-selftest.log`, `e2e-nether.log`, `e2e-nether-selftest.log`,
  `e2e-spider.log`, `e2e-spider-selftest.log`); raw slot captures are kept in
  `ports/_shared/evidence/betterdungeons/processors/`.

### Verification

Final ladder (`tools/check.sh` via `build-slot.sh`, remote;
`processors/ladder-final.log`): unit **50 passed**; clippy `-D warnings`
clean; `cargo fmt --check` clean; `cargo horizon-mod build`; `check` exit 0;
`fits` → **`11cd443  made for`**; package rebuilt byte-identical (sha above).
The remote run's content check fails only on the known remote-zlib oracle
drift (`stair2_3.nbt`, slices 2–5 note) so `CHECK_EXIT:1` remotely; locally
`CONTENT CHECK:PASS` (`processors/content-local.log`, exit 0) — local PASS
is the evidence, per brief. Gates: `check-slice.py betterdungeons --strict`
exit 0; `check-e2e-logs.py betterdungeons --strict` exit 0 and
`betterdungeons-e2e --strict` exit 0 (one pre-existing 0-byte stale slot log
in the owned evidence dir was removed, slice-4 precedent).

### Coverage after this slice

| family | status | proof |
|---|---|---|
| `small_dungeon` | tested | slice-1 leg re-run on 0.2.5: identical 20/4/107/331, `PASS` + `EXIT:0`, selftest `EXIT:1` |
| `skeleton_dungeon` | tested | this section: 615 stone bricks, nearest spawner `minecraft:skeleton` (pig gone), control refusal, `SELFTEST=1` `EXIT:1` |
| `zombie_dungeon` | tested | this section: mossy delta +2869, nearest spawner `minecraft:zombie`, control refusal, `SELFTEST=1` `EXIT:1` |
| `small_nether_dungeon` | tested | slice-3 leg re-run on 0.2.5: 2082 nether bricks, `PASS` + `EXIT:0` |
| `spider_dungeon` | tested | slice-4 leg re-run on 0.2.5: 494 cobwebs, `PASS` + `EXIT:0`, selftest `EXIT:1` |
| skeleton/zombie Java processors | tested, one part blocked | inventory table above; `zombie_main_stairs_processor` = `blocked(PieceContext::set_block outside chunk_box)`, marker → cave air (Java fallback) |
| aggregate `better_dungeons` tag, 2 biome modifiers | not ported | gap 2, separate feature |
| config file / toggles | not ported | gap 3; defaults compiled in |

## Slice 7 — gap 2: aggregate tag + `vanilla_dungeon_removal` biome modifier (0.2.6)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Pin: Horizon `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` + mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`. Package **0.2.6**:
`betterdungeons.hmod` 527,775 B, SHA-256
`1915559e3f8e8667187e881a54fc33fc42f5156e95d75e7f8f576738433604db` (changed
from 0.2.5's 524,880 B / `3875a490…`, so the patch bump stands). LGPL-3.0-only:
publishable yes with this source; nothing published by this slice
(orchestrator appends to PR #1926).

### Gate first — measured, not assumed

| part | jar (5.1.4, verified by reading entries) | pin surface at `11cd443` | verdict |
|---|---|---|---|
| aggregate tag | `data/betterdungeons/tags/worldgen/structure/better_dungeons.json`: `replace:false`, values `[small_dungeon, spider_dungeon, skeleton_dungeon, zombie_dungeon, small_nether_dungeon]` (all `betterdungeons:`) | content-root worldgen tag merge (`tags/worldgen/` files load, slice-1 biome tags precedent) | **implemented** (verbatim carry) |
| `vanilla_dungeon_removal` | ONE modifier shipped in two loader copies: `forge/biome_modifier/vanilla_dungeon_removal.json` (`forge:remove_features`) and `neoforge/biome_modifier/vanilla_dungeon_removal.json` (`neoforge:remove_features`), identical bodies: biomes `#betterdungeons:has_structure/small_dungeon`, features `[minecraft:monster_room, minecraft:monster_room_deep]`, step `underground_structures` (driven upstream by `ConfigurationSectionVanillaRemoval`) | **stamped**: `method:BiomeModifiersRegistrar::declare_biome_modifier` in `surface.json`; `world/biome_modifier.rs:113` `RemoveFeatures { features, steps }`; engine consumes declarations in `vanillagen.rs` (`biome_modifiers_over_packs(..., &declared)`) and data files in `mod_content_biomes.rs` (folders `/neoforge/biome_modifier/`, `/forge/biome_modifier/`) | **implemented, both routes** (below) |
| `remove_basalt_columns_feature_in`, `remove_delta_feature_in` | `data/yungsapi/tags/worldgen/structure/*.json`, each `values:[betterdungeons:small_nether_dungeon]` — structure **tags in the yungsapi namespace**, not biome modifiers in this jar | no consumer: the modifiers that read them live in the unported yungsapi library jar; a content mod also may not own the `yungsapi` namespace | `blocked(yungsapi namespace not owned; consumer modifier absent)` — not guessed into direct feature removals |

The brief's "two `remove_*_feature_in` biome modifiers" is corrected by the
artefact: there is one removal modifier (two loader copies of one file) and
two yungsapi tags. `blocked(PieceContext::set_block outside chunk_box)` for
`ZombieMainStairsProcessor` re-checked at this pin: still absent
(`structure_type.rs` drops `set_block` outside `chunk_box`), unchanged.

### TDD red → green

Red (`evidence/betterdungeons/gap2/red.log`, slot exit 101): the two new
tests failed to compile — `vanilla_removal` unresolved (11 errors), the
feature missing, not a typo. Green: **52 unit tests passed** (50 + 2):
`the_aggregate_tag_names_exactly_the_five_carried_structures` (exact jar
order; every id is a carried structure def or the spider id) and
`vanilla_dungeon_removal_removes_only_the_vanilla_monster_rooms` (exact id,
biome selector, both features, step; `removes()` false for another step and
for `minecraft:ore_dirt`; readout names both).

### What changed

- **Pure spec** (`src/runtime.rs`, `vanilla_removal` module): `ID`,
  `BIOMES`, `FEATURES`, `STEPS`, `AGGREGATE_TAG`, `AGGREGATE_STRUCTURES` and
  `removes(feature, step)`; `status_lines` gains one `gap2:` line.
- **Glue** (`src/support.rs`): `register` declares the modifier through
  `declare_biome_modifier` (`RemoveFeatures` on
  `#betterdungeons:has_structure/small_dungeon` biomes) and refuses the mods
  on error (`cx.refuse`), so a refused declaration cannot silently leave
  vanilla monster rooms generating.
- **Carry** (`tools/carry.py` VERBATIM +2): the aggregate tag and the
  **neoforge copy** of `vanilla_dungeon_removal.json`, both verbatim from
  the jar (130 files; `carry.py --check` green). The forge copy is the same
  modifier for the other loader; 26.3 reads the neoforge folder, so it is
  carried as jar evidence, not duplicated (duplicating one removal would
  still be idempotent, but the second copy buys nothing).
- **Both routes ship** (the `actuallyadditions` precedent): the code
  declaration is consumed by the vanillagen chain over a world's data
  packs; the data file is what the content root applies into its built
  biome bundle. Measured in game (below), the bundle reflects only the
  data file, so neither alone was left to carry the claim.

### Measured in game at `11cd443` on 0.2.6 (`tools/e2e-gap2.sh`)

A harness parser bug was found and fixed on the way: 26.3 biome `features`
is a list of step lists, so a flat-string parser read a vacuous 0/0. The
parser now collects strings recursively. With the correct parser the
code-declaration-only package still showed plains `monster_room=1,
monster_room_deep=1` in the built bundle — the measurement that put the
data file in the package. Final leg (evidence
`betterdungeons-e2e/e2e-gap2.log`):

| probe | parsed result |
|---|---|
| `/betterdungeons status` | names `vanilla_dungeon_removal` + `betterdungeons:better_dungeons` |
| own structure (`place structure betterdungeons:small_dungeon`, slice-1 box) | stone_bricks 0 → **20** |
| built content-root bundle `worldgen/biomes.json`, `minecraft:plains` features (modded) | `monster_room=0`, `monster_room_deep=0` |
| control oracle: prepared 26.3 `plains.json` (no content root is built without mods) | `monster_room=1`, `monster_room_deep=1` — differential holds |
| content warnings mentioning the modifier | none (a skipped modifier warns) |
| control game | `Unknown or incomplete command`; `There is no structure with type "betterdungeons:small_dungeon"`; 0 stone bricks |

`SELFTEST=1`: `FAIL: SELFTEST: monster_room is removed in plains, so the
assertion is alive` + `E2E EXIT:1` (`e2e-gap2-selftest.log`). Regressions on
0.2.6, same run: slice-1 `PASS` + `EXIT:0` (20/4/107/331, skeleton spawner,
2 chests); slice-3 nether `PASS` + `EXIT:0` (2082 nether bricks); slice-5/6
`e2e-new` `PASS` + `EXIT:0` (skeleton 615 stone bricks, spawner
`minecraft:skeleton`; zombie mossy delta +2869, spawner
`minecraft:zombie`); spider `PASS` + `EXIT:0` (494 cobwebs). Headless legs:
no screenshot oracle is claimed.

**Limits, stated honestly.** `horizon-ctl` has no per-biome feature-list
query and no chunk-generation census, so the removal is proved on the
generator's applied biome table (the built content-root bundle, which is
what generation reads) plus the absence of skip warnings — not by scanning
generated chunks for vanilla monster rooms, which would also be
probabilistic (rooms are sparse per chunk) and would need the own-dungeon
signatures excluded. `plains` stands for the whole
`#betterdungeons:has_structure/small_dungeon` selector: the modifier
resolves the tag at apply time, and plains reaches it as an explicit tag
value.

### Verification

Ladder (`tools/check.sh` via `build-slot.sh`, remote;
`gap2/ladder2.log`): unit **52 passed**; clippy `-D warnings` clean;
`cargo fmt --check` clean; `cargo horizon-mod build`; `check` exit 0;
`fits` → **`11cd443  made for`**; package rebuilt byte-identical to the sha
above. The remote run's content check fails only on the known remote-zlib
oracle drift (`stair2_3.nbt`, slices 2–6 note) so `CHECK_EXIT:1` remotely;
locally `CONTENT CHECK:PASS` (299 carried files, 376 states;
`gap2/content-local.log`, exit 0) — local PASS is the evidence, per brief.

### Coverage after this slice

| family | status | proof |
|---|---|---|
| `small_dungeon` | tested | slice-1 leg re-run on 0.2.6: 20/4/107/331, `PASS` + `EXIT:0` |
| `skeleton_dungeon` | tested | `e2e-new` re-run on 0.2.6: 615 stone bricks, `minecraft:skeleton` spawner, `PASS` + `EXIT:0` |
| `zombie_dungeon` | tested | `e2e-new` re-run on 0.2.6: mossy delta +2869, `minecraft:zombie` spawner, `PASS` + `EXIT:0` |
| `small_nether_dungeon` | tested | slice-3 leg re-run on 0.2.6: 2082 nether bricks, `PASS` + `EXIT:0` |
| `spider_dungeon` | tested | spider leg re-run on 0.2.6: 494 cobwebs, `PASS` + `EXIT:0` |
| skeleton/zombie Java processors | tested, one part blocked | slice 6; `blocked(PieceContext::set_block outside chunk_box)` re-checked this pin, still absent |
| aggregate `better_dungeons` tag | tested | verbatim carry; exact-membership unit test; readout names it in game |
| `vanilla_dungeon_removal` biome modifier | tested | both routes; built bundle plains 0/0 vs vanilla oracle 1/1; no skip warnings; `SELFTEST=1` `EXIT:1` |
| `remove_basalt_columns_feature_in` / `remove_delta_feature_in` tags | blocked | `blocked(yungsapi namespace not owned; consumer modifier absent)` — gate table above |
| config file / toggles | not ported | gap 3; defaults compiled in — next slice below |

## Slice 8 — gap 3: config file and toggles (0.2.7)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Pin: Horizon `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` + mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`. Package **0.2.7**:
`betterdungeons.hmod` 533,232 B, SHA-256
`fabf5431510c8dbd5d475fbc987fc0b3b00ef4c593c7101d8978f448a416c4b0` (changed
from 0.2.6's 527,775 B / `1915559e…`, so the patch bump stands).
LGPL-3.0-only: publishable yes with this source; nothing published by this
slice (orchestrator appends to PR #1926).

### Gate first — jar toggle inventory against the pin surface

Jar 5.1.4 (`YungsBetterDungeons-1.21.1-NeoForge-5.1.4.jar`, sha256
`61816c3b…`): one NeoForge **COMMON** spec (`ConfigModuleNeoForge` class:
`registerConfig` + `COMMON`), classes `ConfigGeneralNeoForge`,
`ConfigSmallDungeonsNeoForge`, `ConfigSmallNetherDungeonsNeoForge`,
`ConfigZombieDungeonNeoForge`; the same keys/defaults as the upstream
`ConfigModule.java` (read, behaviour only). Twelve generation keys:

| jar key (section) | default | gates upstream | pin verdict |
|---|---|---|---|
| `general.enableHeads` | true | `HeadProcessor.java:31`, `SmallNetherDungeonHeadProcessor.java:32` | **implemented** (`KIND_HEAD`, `KIND_NETHER_HEAD`) |
| `general.enableNetherBlocks` | true | `NetherBlockProcessor.java:31`; zombie lantern `ZombieMainStairsProcessor.java:203` | **implemented** (`KIND_NETHER_BLOCK`); the lantern half rides the blocked staircase processor |
| `smallDungeons.bannerMaxCount` | 2 (0..=8) | `SmallDungeonBannerProcessor.java:108` | **implemented** (`KIND_BANNER` small cap) |
| `smallDungeons.chestMinCount` | 1 | `SmallDungeonChestProcessor.java:39` | **implemented** (`KIND_CHEST`) |
| `smallDungeons.chestMaxCount` | 2 | `SmallDungeonChestProcessor.java:41` | **implemented** (`KIND_CHEST`) |
| `smallDungeons.enableOreProps` | true | `SmallDungeonOreProcessor.java:46` | **implemented** (`KIND_ORE`) |
| `smallNetherDungeons.enabled` | **false** | `SmallNetherDungeonStructure.java:100` | **implemented** gate in `find_generation_point`; default-on deviation retained (below) |
| `smallNetherDungeons.bannerMaxCount` | 2 (0..=8) | `SmallNetherDungeonBannerProcessor.java:128` | **implemented** (`KIND_BANNER` cap chosen by the piece's processor list) |
| `smallNetherDungeons.witherSkeletonsDropWitherSkulls` | true | `SmallNetherDungeonMobSpawner.java:94,141` | `blocked(no spawner-mob drop hook; vanilla drops retained)` — parsed + named |
| `smallNetherDungeons.blazesDropBlazeRods` | true | `SmallNetherDungeonMobSpawner.java:98,145` | `blocked(no spawner-mob drop hook; vanilla drops retained)` — parsed + named |
| `zombieDungeons.zombieDungeonMaxSurfaceStaircaseLength` | 20 | `ZombieMainStairsProcessor.java:61` | `blocked(PieceContext::set_block outside chunk_box)` (slice 6) — parsed + named |
| `general.removeVanillaDungeons` | true | Fabric biome modifier only (`ConfigModule.java:13-14`; absent from the NeoForge spec) | not a NeoForge-jar key; slice 7 ships the removal always on the data route |

Pin surface at `11cd443`: **stamped** — `ConfigKind` has `Client` / `Common`
/ `Server` (`surface.json` `type:ConfigKind`); hooks `register_configs`,
`config_loading`, `config_reloading`, `config_unloading`; `Config::new` +
`.file(...)`. Engine (`native_configs.rs`): a **Server** config loads before
each world opens (`native_configs_server_start`), read from the world's
`serverconfig/<file>` else the game's `config/<file>`, the default text
written when missing; changed files reload on a 1 s poll; server configs
unload at server stop. The port registers **Server** (not the jar's Common):
the toggles are worldgen/server-side, and the Server load is the
generation-time read this slice gates on — Common loads on the window
client, which a headless world never reaches. Grep log:
`evidence/betterdungeons/config/` (this section's measurements).

Deviations kept, recorded: (1) `smallNetherDungeons.enabled` defaults **on**
here against the jar's false — the slice-3 deviation, now user-turnable in
the file (an explicit `enabled = false` stops generation, gate in
`SmallNetherDungeonType::find_generation_point` with the refusal recorded in
the readout). (2) Head removal writes `cave_air` (the port's processor
convention, slice 3). (3) A toggle changed after a dungeon placed never
regenerates it — upstream's `worldRestart` semantics; `config_reloading`
applies to the next generation.

### TDD red → green

Red (`config/red.log`, slot exit 101): 25 compile errors — `settings`
unresolved, the feature missing. Green: **59 unit tests passed** (52 + 7):
`the_default_settings_match_the_jar_config`,
`a_config_file_parses_each_toggle` (every key, sections, unknown/malformed
values keep defaults), `the_formatted_default_config_round_trips_and_names_each_key`,
`banner_counts_clamp_to_the_jars_range` (the jar's 0..=8),
`heads_disabled_replaces_the_skull_with_cave_air` (on keeps, off replaces),
`ore_props_and_nether_blocks_off_replace_their_blocks`,
`zero_chest_counts_remove_every_chest` (decorate over 8 seeds).

### What changed

- **Pure settings** (`src/runtime.rs`, `settings` module): `Settings` struct
  (all twelve keys), `DEFAULT`, `parse` (section-aware — `bannerMaxCount`
  follows its section, as upstream's two same-named keys do; banner clamps
  0..=8, counts floor at 0, unknown/malformed keeps the default), and
  `format_settings` (the jar's sections/keys). `decorate`/`assemble`/
  `plan_counts` take `&Settings`; `apply` reads the fields (one
  `#[expect(clippy::too_many_arguments, reason = …)]`).
- **Glue** (`src/support.rs`, `src/lib.rs`): `register_configs` pushes
  `Config::new("betterdungeons", ConfigKind::Server, default).file("betterdungeons-server.toml")`;
  `config_loading`/`config_reloading` parse into the static slot (the
  registered types are unit structs the game owns, so the slot is a
  `Mutex`, the `REFUSAL` precedent); `config_unloading` resets to defaults;
  `post_process` and `generate` snapshot the slot; the readout's settings
  line names every toggle value in force.
- **Harness fix** (`tools/e2e.sh`): the slice-1 leg failed once on
  `FAIL: the readout does not name the registered structure types` with the
  full readout present in the log — measured cause: `echo "$STATUS" | grep -q`
  under `pipefail`, grep exits at the line-2 match and echo's write of the
  now-500-line readout dies on SIGPIPE, failing the pipeline. The STATUS
  greps are here-strings now; the leg re-ran green with identical counts.
  (First-fail log kept: `config/regress-e2e.log`.)

### Measured in game at `11cd443` on 0.2.7 (`tools/e2e-config.sh`)

| leg | parsed result |
|---|---|
| A heads-off (file pre-written in the scratch `config/` before launch) | readout names `enableHeads=false`; place → 20 stone bricks; skull sum **0** (every head id 0) |
| B default-on (no file; game writes it) | written `betterdungeons-server.toml` has `enableHeads = true`; readout names `enableHeads=true`; skull sum **1** (`skeleton_skull=1`) |
| C control (same Nightly, no package) | `Unknown or incomplete command`; `There is no structure with type "betterdungeons:small_dungeon"`; 0 bricks, 0 skulls |

The brief's literal form `ctl find-block skull 48 | jq .count` reads **0 in
both legs** (exact-id lookup; `skull` is not a block id) — the load-bearing
count is the head-shaped sum quoted above, logged per id in
`e2e-config.log`. Anchor-aware as slice 5: after the place the player is
game-`tp`ed onto the nearest placed stone brick before counting. The
default-on count is draw-dependent (1 this seed); ≥1 is the assertion.
`SELFTEST=1`: `FAIL: SELFTEST: skulls stayed off with heads disabled, so the
assertion is alive` + `E2E EXIT:1` (`e2e-config-selftest.log`). Regressions
on 0.2.7, same run: slice-1 small `PASS` + `EXIT:0` (20/4/107/331, skeleton
spawner, 2 chests; its `SELFTEST` `EXIT:1` re-run); slice-3 nether `PASS` +
`EXIT:0` (2082 nether bricks); slice-5/6 `e2e-new` `PASS` + `EXIT:0`
(skeleton 615 stone bricks; zombie mossy delta +2869); spider `PASS` +
`EXIT:0` (494 cobwebs); gap2 `PASS` + `EXIT:0`. Headless legs: no
screenshot oracle is claimed.

### Verification

Ladder (`tools/check.sh` via `build-slot.sh`, remote;
`config/ladder3.log`): unit **59 passed**; clippy `-D warnings` clean;
`cargo fmt --check` clean; `cargo horizon-mod check` exit 0; `fits` →
**`11cd443  made for`**; package rebuilt byte-identical to the sha above.
The remote run's content check fails only on the known remote-zlib oracle
drift (`stair2_3.nbt`, slices 2–7 note) so `CHECK_EXIT:1` remotely; locally
`CONTENT CHECK:PASS` (`config/content-local.log`, exit 0) — local PASS is
the evidence, per brief. `verify-sdk-package.py betterdungeons` → **1/1**
exit 0. Gates: `check-slice.py betterdungeons --strict` and
`check-e2e-logs.py betterdungeons{,-e2e} --strict` exit 0 (recorded in the
dispatch report).

### Coverage after this slice

| family | status | proof |
|---|---|---|
| `small_dungeon` | tested | slice-1 leg re-run on 0.2.7: 20/4/107/331, `PASS` + `EXIT:0`, selftest `EXIT:1` |
| `skeleton_dungeon` | tested | `e2e-new` re-run on 0.2.7: 615 stone bricks, `PASS` + `EXIT:0` |
| `zombie_dungeon` | tested | `e2e-new` re-run on 0.2.7: mossy delta +2869, `PASS` + `EXIT:0` |
| `small_nether_dungeon` | tested | slice-3 leg re-run on 0.2.7: 2082 nether bricks, `PASS` + `EXIT:0` |
| `spider_dungeon` | tested | spider leg re-run on 0.2.7: 494 cobwebs, `PASS` + `EXIT:0` |
| skeleton/zombie Java processors | tested, one part blocked | slice 6; `blocked(PieceContext::set_block outside chunk_box)` re-checked this pin, still absent |
| aggregate `better_dungeons` tag | tested | slice 7 |
| `vanilla_dungeon_removal` biome modifier | tested | slice 7 |
| `remove_basalt_columns_feature_in` / `remove_delta_feature_in` tags | blocked | `blocked(yungsapi namespace not owned; consumer modifier absent)` |
| config `enableHeads` | tested | this section: heads-off skull sum 0 vs default-on 1 in game, readout names the value, `SELFTEST=1` `EXIT:1` |
| config `enableNetherBlocks`, `enableOreProps`, banner/chest counts | tested (unit) | `apply` reapplies each replacement rule under custom settings; spawn counts under defaults unchanged in every regression leg |
| config nether `enabled` + `bannerMaxCount` | implemented, default-on deviation | gate in `find_generation_point`; parse/clamp/readout unit-tested; explicit `false` stops generation |
| config spawner-drop toggles | blocked | `blocked(no spawner-mob drop hook; vanilla drops retained)` — parsed + named only |
| config zombie staircase length | blocked | `blocked(PieceContext::set_block outside chunk_box)` — parsed + named only |

## Next slice

**Family:** gaps 6+7 — the carried structure definitions' `liquid_settings`
(`ignore_waterlogging`, all five definitions) and `spawn_overrides` (the
skeleton and spider definitions carry monster packs; the rest carry `{}`),
gated first on the pin's consumption surface.
**Exact gap lines:** gap 6 ("`liquid_settings` … reported, but the port does
not implement waterlogging behaviour") and gap 7 ("`spawn_overrides` are
carried empty … not read"), notes §Gaps.
**Why it fits the tier:** `tier data` with the deep native half; both fields
are definition data the port already carries, so the slice is a pin-surface
gate plus, if present, `post_process` water handling / pack spawning in the
glue — no new mechanics beyond the definitions.
**In-game assertion:** gate first with a grep log over the pin engine
(`spawn_overrides` returned 0 hits in `horizon-world` and `surface.json` at
dispatch time — re-measure). If still unconsumed, record
`blocked(spawn_overrides)` per definition with the grep and implement only
the liquid half: `ignore_waterlogging` asserted by placing
`betterdungeons:small_dungeon` overlapping a water column and reading back,
via `ctl block`, a placed waterloggable template block whose state keeps its
template `waterlogged=false` (count 0→≥1 of such readbacks), with the
unmodded control refusing the structure and `SELFTEST=1` inverting to
`FAIL`/`EXIT:1`. (Re-check
`blocked(PieceContext::set_block outside chunk_box)` for
`ZombieMainStairsProcessor` at every new pin before other work.)

## Slice 9 — gaps 6+7: liquid_settings + spawn_overrides (0.2.8)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices, rust-review, rust-port

Pin: Horizon `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` + mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`. Class `content`, tier `data` with
the deep native half. Package **0.2.8**: `betterdungeons.hmod` 535,395 B,
SHA-256 `d30f3cd72c458fa95ac4d86177dcabea80cdc61048918c80ec12fdd4fd6bd97b`
(changed from 0.2.7's 533,232 B / `fabf5431…`, so the patch bump stands).
LGPL-3.0-only:
publishable yes with this source; nothing published by this slice
(orchestrator appends to PR #1926).

### Gate first — measured, per part (evidence `liquid/gate-grep.log`)

| part | pin surface at `11cd443` | verdict |
|---|---|---|
| `liquid_settings` (engine jigsaw route) | honoured: `horizon-world` `structure/start.rs:389` (`waterlogging = liquid_settings != ignore_waterlogging`), `jigsaw.rs:163-170` element override, `:685` decode | not this port's route: all five structures are own Mod types (`start.rs:449-457` Mod kind takes the whole definition as a config Tag; `:1635-1647` calls `find_generation_point` only), and the placement write (`native_structure_types.rs:183-202` → `legacy.rs:322-332` `write_block`) sets the port's state verbatim with no waterlogging adjustment |
| `liquid_settings` (this port) | `runtime::Config` had no field; `support::decode_config` read neither field; `pools::StructureDef.liquid_settings` was carried + reported only. A pack edited to `apply_waterlogging` would have been silently placed dry | **implemented**: `LiquidSettings` decoded into `Config` + `Piece`, refused by `config_supported` when not the carried value, applied in `decorate` (`with_liquid`: ignore = template state verbatim; apply = world-water flip through the carried table). Spider pieces write no waterloggable block (cobweb/wool/cobble/cave_air/chest/spawner palette), so its definition's ignore is vacuous there |
| `spawn_overrides` consumption | **consumed in `horizon-client`** (0 hits in `horizon-world` and `surface.json` — the dispatch-time claim re-measured true, but scoped too narrowly): `mobs/spawn_selection.rs:707-776` `StructureSpawns::load` (built bundle + `data/<ns>/worldgen/structure/*.json`), `:846-863` `mobs_at` first-referenced-structure rule, `game/mobs/natural_spawning.rs:1029-1052` locator. Engine test `mod_content_structure_modifier_tests.rs:77` loads packs from a built content root | **real consumption surface** — but see the count defect below |
| spawn `count` shape | `horizon-client-render` `biome.rs:26-56` `parse_entries` reads **only** `count` (`number | minecraft:constant | {min_inclusive,max_inclusive}`). Vanilla 26.3 fortress entries use that shape. The jar/packaged entries carried 1.21.1 `minCount`/`maxCount`, which parse as (1,1) — each pack degenerated to one mob | **fixed**: `carry.py` (spider) and `carry_new.py` (skeleton/zombie) now convert `minCount`/`maxCount` → uniform `count`, mirroring horizon-port-pack's own `spawner()` upgrade (`upgrade/registries.rs:76-92`) which its carry output had not applied here. `check_content.py` pins the converted shape per definition |
| `blocked(PieceContext::set_block outside chunk_box)` | unchanged: `structure_type.rs:291-307` (outside `chunk_box` skipped silently); `native_structure_types.rs:184-191` returns false outside the box | **still blocked**, re-checked at this pin before other work |

Definition inventory (packaged, measured — the brief's "skeleton and spider
packs, the rest `{}`" is corrected by the artefact: zombie carries one too):

| definition | `liquid_settings` | `spawn_overrides` |
|---|---|---|
| `small_dungeon` | ignore | `{}` |
| `small_nether_dungeon` | ignore | `{}` |
| `skeleton_dungeon` | ignore | monster/piece: skeleton w100, count uniform 4..15 |
| `zombie_dungeon` | ignore | monster/piece: zombie w100, count uniform 4..15 |
| `spider_dungeon` | ignore | monster/piece: spider w100 4..15, cave_spider w50 4..8 |

### TDD red → green

Unit red (`liquid/red.log`, slot exit 101): 11 errors — `LiquidSettings`
unresolved, the feature missing. Green: **63 unit tests passed** (59 + 4):
`ignore_waterlogging_keeps_the_template_state_in_water`,
`apply_waterlogging_takes_the_worlds_water`,
`a_config_with_apply_waterlogging_is_refused`,
`a_dry_template_block_placed_into_water_stays_dry` (decorate over a water
world keeps every compared block's template waterlogged value).
Content red (`liquid/content-red.log`, exit 1): the three packs in
`minCount` shape against the pinned 26.3 `count` expectation. Green:
`CONTENT CHECK:PASS` locally (`liquid/content-green.log` +
`content-local-final.log`; remote run shows only the known `stair2_3.nbt`
zlib oracle drift, slices 2–8 note).

### What changed

- **Pure rule** (`src/runtime.rs`): `LiquidSettings` (decode/name/
  `waterlogged_after`), `Config.liquid_settings`, `Piece.liquid_settings`
  (from the config at assembly; children inherit the parent piece's),
  `config_matches` requires the carried value, `with_liquid` in `decorate`
  flips a waterloggable state's `waterlogged` prop under apply (unreachable
  for carried configs — the gate refuses apply — and identity under ignore,
  which is every shipped definition). Readout config lines name
  `liquid_settings ignore_waterlogging` per family.
- **Glue** (`src/support.rs`): `decode_config` reads `liquid_settings`
  (absent = vanilla default apply, refused by the gate); saved pieces carry
  a `Liquid` byte (pre-slice-9 saves without it read as ignore — every
  carried definition is ignore).
- **Definitions** (`tools/carry.py`, `tools/carry_new.py`): spawn counts
  converted to 26.3 `count` for skeleton/zombie/spider; manifests re-cut.
  `tools/check_content.py` pins liquid + converted packs per definition and
  exempts `spawn_overrides` from the jar-equality comparisons it now
  legitimately differs on.
- **Harness** (`tools/e2e-liquid.sh`, new): run 1 placed into stone — its
  single 131,769-cell `fill` was refused over the 32,768 limit and the run
  called the dry readbacks water proof. Found by reading the log, fixed
  (banded fills, every reply asserted, water probed before the place), and
  re-run valid. Run-1 log kept at `liquid/e2e-liquid-run1.log`.

### Measured in game at `11cd443` on 0.2.8 (`tools/e2e-liquid.sh`)

| leg | parsed result |
|---|---|
| water box | 5 banded fills `Successfully filled` (32,670/32,641/32,601/21,761/1,071); pre-place probe `ctl block 8 10 8` = `minecraft:water[level=0]` |
| place into water | `Generated structure "betterdungeons:small_dungeon"`; stone_brick_stairs 8 placed |
| dry readbacks | **8** `ctl block` readbacks `waterlogged=false` (e.g. `stone_brick_stairs[facing=north,half=top,shape=straight,waterlogged=false]` at `2 48 -4`), wet 0 |
| built bundle (B1) | `parsed skeleton pack in built bundle: yes` — skeleton w100 count uniform 4..15, `bounding_box piece`, `liquid_settings ignore_waterlogging`, read from the game's built `structures.json` (the loader's first source) |
| spawn watch (B2) | skeleton dungeon at (200,0) placed; player at depth y=-40 (868 stone bricks in radius); parsed `ctl entities` skeleton counts 2, 2, **5** at polls 1–3 (≥ the pack's minCount 4; positions inside the piece logged, e.g. `[205.5,-50,7.6]`) |
| control (no package) | same water box probed in place; `There is no structure with type "betterdungeons:small_dungeon"`; 0 stone bricks, 0 stairs |
| `SELFTEST=1` | `FAIL: SELFTEST: 8 dry readback(s) into water, so the assertion is alive` + `E2E EXIT:1` |
| control-only run (`GAME=$CONTROL_GAME`) | refuse + `FAIL` + `E2E EXIT:1` |

Honest limit on B2: natural spawns inside the piece are the engine's
consumption path, and the watch proves skeletons reaching ≥5 near the
player inside the placed piece (the definition's own pack floor is 4) with
the bundle shape pinned separately; biome skeletons underground are the
same species, so the count is not species-differential — the differential
is the parsed bundle the loader consumes plus the pack-floor count.

Regressions on 0.2.8, same run, all `PASS` + `E2E EXIT:0`: slice-1 small
(20 stone bricks, 4 polished andesite, 107 mossy cobblestone, 331 cave air,
1 spawner, 2 chests); slice-3 nether (2082 nether bricks, 57 stairs, blaze
spawner); slice-5/6 `e2e-new` (skeleton/zombie shells, family spawner
SpawnData, no pig); spider (484 cobwebs, nearest read back via `ctl block`);
gap2 (plains monster_room/deep removed, own structure places); config
(heads-off skull sum 0 vs default-on 1, readout names both toggles). The
first attempt at the nether/spider/config legs failed on their readout
greps with the expected text present in the log — the slice-8 SIGPIPE class
(`echo "$STATUS" | grep -q` under `pipefail`), present in those three
scripts and only previously fixed in `e2e.sh`; all three now use
here-strings (slice-8 precedent) and re-ran green (`liquid/regress-*-2.log`
in the owned evidence dir; canonical logs in `betterdungeons-e2e/`).
Headless legs: no screenshot oracle is claimed.

### Verification

Ladder (`tools/check.sh` via `build-slot.sh`, remote;
`liquid/ladder-final.log`): unit **63 passed**; clippy `-D warnings` clean;
`cargo fmt --check` clean; `cargo horizon-mod check` exit 0; `fits` →
**`11cd443  made for`**; package rebuilt (sha above). The remote run's
content check fails only on the known remote-zlib oracle drift
(`stair2_3.nbt`) so `CHECK_EXIT:1` remotely; locally
`CONTENT CHECK:PASS` (`liquid/content-local-final.log`, exit 0) — local
PASS is the evidence, per brief.

### Coverage after this slice

| family | status | proof |
|---|---|---|
| `small_dungeon` | tested | slice-1 leg re-run (regressions below) + liquid leg above |
| `skeleton_dungeon` | tested | `e2e-new` re-run + bundle pack + spawn watch above |
| `zombie_dungeon` | tested | `e2e-new` re-run; pack shape pinned in content check (same loader path as skeleton, bundle-proved) |
| `small_nether_dungeon` | tested | slice-3 leg re-run |
| `spider_dungeon` | tested | spider leg re-run; pack shape pinned in content check |
| skeleton/zombie Java processors | tested, one part blocked | slice 6; `blocked(PieceContext::set_block outside chunk_box)` re-checked this pin, still absent |
| aggregate `better_dungeons` tag | tested | slice 7 |
| `vanilla_dungeon_removal` biome modifier | tested | slice 7 |
| `remove_basalt_columns_feature_in` / `remove_delta_feature_in` tags | blocked | `blocked(yungsapi namespace not owned; consumer modifier absent)` |
| config `enableHeads` | tested | slice 8, heads-off/on re-run below |
| config `enableNetherBlocks`, `enableOreProps`, banner/chest counts | tested (unit) | slice 8 |
| config nether `enabled` + `bannerMaxCount` | implemented, default-on deviation | slice 8 |
| config spawner-drop toggles | blocked | `blocked(no spawner-mob drop hook; vanilla drops retained)` — parsed + named only |
| config zombie staircase length | blocked | `blocked(PieceContext::set_block outside chunk_box)` — parsed + named only |
| `liquid_settings ignore_waterlogging` (all five) | tested | this section: config gate + rule unit tests; in-game dry readbacks 8 into a probed water column; control refusal; `SELFTEST=1` `EXIT:1` |
| `spawn_overrides` packs (skeleton/zombie/spider) | tested (skeleton in game; zombie/spider bundle + content-pinned) | this section: count conversion, built-bundle parse, skeleton watch ≥4 |

## Slice 10 — duplicate spider dispatch gate (no change, no bump)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Gate-only dispatch (`var/migration/brief-slice-betterdungeons-spiderdungeon.md`, asking for a
0.2.9 spider slice) landed after slice 4 already shipped this family in full. Slot status first:
5/5 running on other ports, 14 waiting, no betterdungeons orphan lease to adopt. Evidence:
`ports/_shared/evidence/betterdungeons/spider-duplicate-gate.log`.

- **Upstream re-cited:** nest cobweb sphere r=3 @0.5 at `SpiderDungeonNestPiece.java:222`
  (selector `:44`), egg-room r=2 @0.4 at `SpiderDungeonEggRoomPiece.java:208`, rim 15% at
  `SpiderDungeonPiece.java:33`; threshold ≥10 stands as pinned in slice 4 (93 r=3 candidates).
- **Pin re-checked at `11cd443`:** `register_structure_type` at `parts/structures.rs:19`;
  `set_block` outside `chunk_box` still skipped silently (`structure_type.rs:305-307`) — the
  slice-3/6 `blocked(...)` limit, unchanged; spider glue clips per chunk as shipped.
- **Already shipped and proven on current bytes:** `src/spider.rs` (full tunnel/nest/egg-room
  graph), `betterdungeons:spider_dungeon` registered, package **0.2.8** 535,395 B sha256
  `d30f3cd7…fd6bd97b` unchanged. Canonical legs on these bytes: spider cobweb 0→**484**
  (`Generated structure "betterdungeons:spider_dungeon"`), control refusal + 0, `SELFTEST`
  `EXIT:1`; skeleton/zombie (`e2e-new`), nether and config-toggle legs `EXIT:0` in the same set.
  Both strict gates re-run at this gate: exit 0.
- **No bump:** 0.2.9 is verified unused and left unused — re-implementing slice 4 or bumping
  the version string alone would redo verified work / create an evidence-only version, both
  refused by campaign ruling. Publishable remains the existing 0.2.8 (LGPL-3.0-only).

## Next slice

**Family:** blocked-symbol re-verification at the next pin — every remaining
gap in this port is a `blocked(<symbol>)` or a recorded deviation, so the
slice is a pin-surface gate first, then the first unblocked part.
**Exact gap lines:** config spawner-drop toggles
"`blocked(no spawner-mob drop hook; vanilla drops retained)`"; zombie
staircase "parsed + named, `blocked(PieceContext::set_block outside
chunk_box)`"; yungsapi tags
"`blocked(yungsapi namespace not owned; consumer modifier absent)`"
(notes §Gaps + slice-9 coverage).
**Why it fits the tier:** `tier data` with the deep native half; each
unblock is definition/glue data the port already carries parsed and named,
so the slice is a surface gate plus, if a symbol lands, wiring the named
toggle/processor — no new mechanics beyond the definitions.
**In-game assertion:** gate first with a grep log over the new pin (spawner
drop hook in `surface.json`/SDK, `PieceContext` write surface in
`structure_type.rs`, a `yungsapi` consumer). If `set_block` gains an
outside-`chunk_box` (or cross-chunk) write: place
`betterdungeons:zombie_dungeon`, read back the surface staircase blocks
outside the start chunk via `ctl block` (count 0→≥1 of the processor's
staircase cells), with the unmodded control refusing the structure and
`SELFTEST=1` inverting to `FAIL`/`EXIT:1`. If a spawner-mob drop hook
lands: kill a blaze from a placed nether spawner via `ctl` and assert the
rod drop appears/disappears with `blazesDropBlazeRods` toggled in the
server config (parsed drop count), same control/`SELFTEST` shape.

## Slice 11 — spawner-drop toggles: generation-time empty death loot table (0.2.9)

Skills: superpowers/using-superpowers, writing-plans, test-driven-development, systematic-debugging, verification-before-completion; BeautifulRust/rust-best-practices

Pin: Horizon `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` + mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`. Class `content`, tier `data` with
the deep native half. Package **0.2.9**: `betterdungeons.hmod` 536,742 B,
SHA-256 `4b9033607034843c86f9459cb2cc20aa46759b699c3060bee102b87956ec5d2e`
(changed from 0.2.8's 535,395 B / `d30f3cd7...`, so the patch bump stands;
0.2.9 was verified unused against the main entry at slice 10 — re-checked
in `spawnerdrops/main-entry.log`, head record still 0.2.1). LGPL-3.0-only:
publishable yes with this source; nothing published by this slice
(orchestrator appends the Update). Changelog 0.2.9: the
smallNetherDungeons.blazesDropBlazeRods and witherSkeletonsDropWitherSkulls
config toggles now take effect for mobs the small nether dungeon spawners
make (off stamps DeathLootTable minecraft:empty into their SpawnData, so
they roll no death loot; natural and summoned mobs of the same kinds are
unaffected), proven in game with toggles on/off parsed drop counts.

Adoption note (provider-outage respawn): the predecessor's gate, TDD red,
implementation, launcher build and e2e runs 1-9 plus regression loop are
on disk under `evidence/betterdungeons/spawnerdrops/` and were adopted
after re-verifying their bytes (run9 `PASS` + `EXIT:0`, selftest
`FAIL` + `EXIT:1`, all regress legs `PASS`). Its package (83c90333..., 536,760 B)
is superseded: ladder1 failed clippy on a single-element loop in a
support test (`support.rs` `for field in ["SpawnData"]`), which this
respawn fixed minimally (test code only), so every in-game leg below was
re-run on the final bytes. Slot status first: no orphan betterdungeons
lease (other ports only); two 0-byte stale slot logs in the owned evidence
dirs were removed (slice-6 precedent) so the strict e2e gate can pass.

### Gate first — measured, per surface (evidence `spawnerdrops/gate1.log`–`gate5.log`)

| part | measured surface | verdict |
|---|---|---|
| upstream semantics | `SmallNetherDungeonMobSpawner.java:94-100` (spawn-potential entity) and `:141-147` (next-spawn entity): with `witherSkeletonsDropWitherSkulls=false` or `blazesDropBlazeRods=false` (defaults true, `ConfigModule.java:30-31`) the spawner stamps `DeathLootTable=minecraft:empty` into the mob's SpawnData. The toggle governs only mobs that spawner makes — it is generation-time stamping, not a death-time filter | the port must stamp, not filter drops |
| `hook:entity_drop_item` | listen-only; event is `(entity: u32, item, count, pos)` — no kind, no spawn origin | cannot discriminate spawner origin (and arrives per item after the roll) |
| `hook:loot_drops` / `LootDrops` | context fields `table, dimension, origin, block, entity: Option<(u32, kind)>, player, damage_source, tool, luck, used` (`item/types.rs:122`) — no `SpawnReason`, no spawner position; `hook:living_drops` likewise names only entity/kind/source/drops | death-hook discrimination of dungeon-spawner origin: **not available, and not needed** |
| `finalize_spawn` (not used) | carries `SpawnReason::Spawner` and `SpawnSource::Block(pos)` (`gate3.log`) — origin exists at spawn time, but upstream's mechanism needs none of it | recorded, not built on |
| pin consumption of the stamp | the pin loads `DeathLootTable` from entity NBT into `death_loot_table` (`entity_nbt.rs:1997-1999`) and `die` rolls the mob's own table instead of its type's (`mobs/drops.rs:747-757`, test doc `:874-876`) | **GATED**: stamping `minecraft:empty` into the spawner's SpawnData entity suppresses exactly that spawner's mobs |
| slice-8 config paths | `Settings.wither_skeleton_skull_drops` / `blaze_rod_drops` parsed from `[smallNetherDungeons]` in `betterdungeons-server.toml` (`runtime.rs:1199-1208`), written by `format_settings` (`:1238-1251`), registered as a `ConfigKind::Server` file (`lib.rs:50-55`, `support.rs:59`); already parsed+named since 0.2.7 | both toggles were already wired to the settings slot; only the generation effect was missing |

Verdict: **implement both toggles by generation-time stamping** — upstream's
own mechanism — and close the slice-8/9
`blocked(no spawner-mob drop hook; vanilla drops retained)` rows. The zombie
staircase `blocked(PieceContext::set_block outside chunk_box)` and yungsapi
`blocked(yungsapi namespace not owned; consumer modifier absent)` rows are
unchanged this pin (slice-10 re-measurement stands; not re-litigated here).

### TDD red → green (predecessor, adopted)

Red (`spawnerdrops/red.log`, slot exit 101): 14 compile errors —
`suppress_spawner_drops`, `Payload::SpawnerNoDrops` and
`spawner_no_drops_nbt` unresolved. Green: **66 unit tests passed**
(63 + 3 new). The three new tests pin only-their-own-mob suppression
(`runtime.rs:3671`, blaze off does not suppress wither skeleton or
skeleton, and vice versa), the payload choice per toggle over real nether
decorations (`runtime.rs:3716`), and the empty table in both the
`SpawnData` and `SpawnPotentials` entities with none on a plain spawner
(`support.rs:1133`, line fixed for clippy by this respawn).

### What changed

- **Pure rule** (`src/runtime.rs`): `settings::suppress_spawner_drops`
  (`:1119-1122`) — blaze with `blazesDropBlazeRods=false`, wither skeleton
  with `witherSkeletonsDropWitherSkulls=false`, nothing else. The
  `KIND_SPAWNER` step (`:1548-1557`) now yields `Payload::SpawnerNoDrops`
  for a suppressed mob, `Payload::Spawner` otherwise. Settings fields/doc
  comments updated (`:1079-1085`).
- **Glue** (`src/support.rs`): `spawner_no_drops_nbt` (`:896-898`) runs
  `spawner_nbt_inner` with `empty_loot`, which inserts
  `DeathLootTable=minecraft:empty` into the entity compound built for both
  `SpawnData` and `SpawnPotentials` (`:929-931`, `:943-960`); dispatch at
  `:623-625`. No death hook is registered — mobs the spawner makes carry
  the empty table, natural/summoned mobs never see it.
- **Unchanged deviation** (slice 3): the wither skeleton spawner's
  netherite armour / stone sword loadout is still not reproduced; the
  toggle stamp itself is upstream's `:94-96,141-143` verbatim behaviour.

### Measured in game at `11cd443` on 0.2.9 (`tools/e2e-spawnerdrops.sh`)

One headless run, config flipped mid-run (the pin reloads server configs;
the readout names the new values). Final-bytes run
(`spawnerdrops/e2e-run11-local.log`, canonical `e2e-spawnerdrops.log`):

| leg | parsed result |
|---|---|
| toggles ON | readout names both toggles `true`; placed blaze spawner at `0 78 0` SpawnData `{entity: {id: "minecraft:blaze"}}` — no `DeathLootTable`; its 3 blazes dropped **3 blaze_rod**. Wither spawner at `1200 85 1200` unstamped; its 2 wither skeletons dropped **2 bone, 1 coal, 0 wither_skeleton_skull** (the skull is a 2.5% roll, logged not asserted). Summoned controls dropped rods=1, bones=1 |
| toggles OFF (file flipped mid-run, fresh dungeons) | blaze spawner `{entity: {DeathLootTable: "minecraft:empty", id: "minecraft:blaze"}}` at `1792 76 1792`; its 4 blazes dropped **0 blaze_rod**. Wither spawner stamped likewise at `2800 60 2800`; its 4 wither skeletons dropped **0 bone, 0 coal, 0 skull**. Summoned controls still dropped rods=1, bones=1 — natural mobs untouched in both settings |
| control (no package) | `There is no structure with type "betterdungeons:small_nether_dungeon"`, 0 nether bricks |
| `SELFTEST=1` | `FAIL: SELFTEST: the toggled-off spawner dropped no blaze_rods, so the assertion is alive` + `E2E EXIT:1` (`e2e-spawnerdrops-selftest.log`) |

The adopted predecessor run9 (`spawnerdrops/e2e-run9.log`) measured the
same shape on the superseded bytes (5 rods/6 kills on, 0/4 off; bones 3/3
on, 0/4 off). Headless legs: no screenshot oracle is claimed.

Regressions on 0.2.9, same binary, all `PASS` + `EXIT:0`
(`spawnerdrops/regress2-*.log`, canonical logs in `betterdungeons-e2e/`):
slice-1 small identical (20 stone bricks, 4 polished andesite, 107 mossy
cobblestone, 331 cave air, skeleton spawner, 2 chests); slice-3 nether
(2082 nether bricks, 57 stairs, blaze spawner); slice-5/6 `e2e-new`
(skeleton 615 stone bricks / `minecraft:skeleton` spawner; zombie mossy
delta +2869 / `minecraft:zombie` spawner); spider (**514 cobwebs** this
draw, ≥10 pinned in slice 4, nearest read back via `ctl block`); gap2
(plains monster_room/deep removed, own structure places); config
(heads-off skull sum 0 vs default-on 1); liquid (8 dry readbacks into a
water column, skeleton pack max=4 in the watch).

### Verification

Ladder (`tools/check.sh`): forwarded first (remote) — unit **66 passed**,
clippy `-D warnings` clean, fmt clean, build, check exit 0, fits
`11cd443  made for`; only the known remote-zlib oracle drift
(`stair2_3.nbt`, slices 2–10) fails content remotely (`CHECK_EXIT:1`,
`spawnerdrops/ladder2-forwarded.log`). Scoped-local ladder for that exact
step: `CHECK_EXIT:0`, `CONTENT CHECK:PASS`, package byte-identical across
the two builds (`spawnerdrops/ladder2-local.log`). Launcher: forwarded
first failed on the remote box (`ALSA's development files, libudev's
development files` missing, exit 10, `launcher2-forwarded.log`);
scoped-local build succeeded (`native-11cd443-e300912c646e`,
`launcher2-local.log`; first local attempt hit a transient launcher
cache lock from another job and the immediate retry passed).
`verify-sdk-package.py betterdungeons` → **1/1**, exit 0
(`spawnerdrops/verify-package2.log`, sha above). The forwarded e2e step
failed with the remote missing its built game binary
(`e2e-run10-forwarded.log`); all e2e legs above are the scoped-local runs
that follow that logged failure.

### Coverage after this slice

| family | status | proof |
|---|---|---|
| `small_dungeon` | tested | slice-1 leg re-run on 0.2.9: identical counts, `PASS` + `EXIT:0` |
| `skeleton_dungeon` | tested | `e2e-new` re-run on 0.2.9: 615 stone bricks, `minecraft:skeleton` spawner |
| `zombie_dungeon` | tested | `e2e-new` re-run on 0.2.9: mossy delta +2869, `minecraft:zombie` spawner |
| `small_nether_dungeon` | tested | nether leg re-run (2082 bricks) + spawner-drop leg this section (blaze/wither spawners from its own pieces) |
| `spider_dungeon` | tested | spider leg re-run on 0.2.9: 514 cobwebs |
| skeleton/zombie Java processors | tested, one part blocked | slice 6; staircase row unchanged (below) |
| aggregate `better_dungeons` tag | tested | slice 7, gap2 leg re-run |
| `vanilla_dungeon_removal` biome modifier | tested | slice 7, gap2 leg re-run |
| `remove_basalt_columns_feature_in` / `remove_delta_feature_in` tags | blocked | `blocked(yungsapi namespace not owned; consumer modifier absent)` — unchanged |
| config `enableHeads` | tested | slice 8, config leg re-run |
| config other generation toggles | tested (unit) | slice 8 |
| config spawner-drop toggles | **tested** | this section: on = unstamped, rods 3 / bones 2 (+1 coal); off = `DeathLootTable=minecraft:empty` stamped in SpawnData readbacks, 0 rods in 4 blaze kills and 0 bone/coal/skull in 4 wither kills; summoned controls drop in both settings; `SELFTEST=1` `EXIT:1` |
| config zombie staircase length | blocked | `blocked(PieceContext::set_block outside chunk_box)` — parsed + named only, unchanged |
| `liquid_settings` / `spawn_overrides` | tested | slice 9, liquid leg re-run |

## Next slice

**Family:** blocked-symbol re-verification at the next pin — the only
remaining gaps are the two blocked rows below, so the slice is a pin-surface
gate first, then the first unblocked part.
**Exact gap lines:** zombie staircase
"`blocked(PieceContext::set_block outside chunk_box)` — parsed + named only";
yungsapi tags "`blocked(yungsapi namespace not owned; consumer modifier absent)`"
(slice-11 coverage table).
**Why it fits the tier:** `tier data` with the deep native half; each unblock
is definition/glue data the port already carries parsed and named, so the
slice is a surface gate plus, if a symbol lands, wiring the named processor —
no new mechanics beyond the definitions.
**In-game assertion:** gate first with a grep log over the new pin
(`PieceContext` write surface in `structure_type.rs`, a `yungsapi` consumer
in `surface.json`/SDK). If `set_block` gains an outside-`chunk_box` (or
cross-chunk) write: place `betterdungeons:zombie_dungeon`, read back the
surface staircase blocks outside the start chunk via `ctl block` (count
0→≥1 of the processor's staircase cells), with the unmodded control refusing
the structure and `SELFTEST=1` inverting to `FAIL`/`EXIT:1`.
