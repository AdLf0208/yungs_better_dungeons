#!/usr/bin/env python3
"""Carry the skeleton_dungeon and zombie_dungeon families into this package.

Slice 6 (0.2.5) moved the two families onto this port's own `StructureType`s
(`betterdungeons:skeleton_dungeon` / `betterdungeons:zombie_dungeon`),
cloning slices 1/3: the templates, pools, loot tables, structure sets and
biome tags stay carried, and only each structure definition's `type` is
rewritten to the registered id. The Java-written processors still cannot be
carried as data (the engine refuses an unknown `processor_type`,
`processor.rs:876`), so the packaged processor lists keep the
`horizon-port-pack` carry's `minecraft:rule` chains; the full chains run in
the port's generated Rust (`tools/gen_tables.py` reads the jar's lists).
The pinned `horizon-port-pack` carry's output is the oracle here, captured
under `carry-work/new-carry/carry/` by

    ports/_shared/carry-work/mvs/bin/horizon-port-pack check <jar> carry-work/new-carry

One defect is fixed on top of that carry: a skeleton stair template names
`minecraft:chain`, which 26.3 renamed to `minecraft:iron_chain`. The small
dungeon port already fixes this in its generated tables; a data carry has to
patch the NBT string itself (length prefix included), or the block is dropped.

    python3 tools/carry_new.py           # write the two families into data/
    python3 tools/carry_new.py --check   # prove every byte and every schema
"""
from __future__ import annotations

import gzip
import hashlib
import json
import os
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
PORT = os.path.dirname(HERE)
ORIGIN = os.path.join(PORT, "carry-work", "new-carry", "carry")
MANIFEST = os.path.join(PORT, "carry-new-manifest.json")
RES = os.environ.get("HORIZON_RES", "/home/adlf/Desktop/horizon/.local/horizon-client/26.3")
FAMILIES = ("skeleton_dungeon", "zombie_dungeon")
EVIDENCE_TOOLS = os.path.join(PORT, "..", "_shared", "evidence", "betterdungeons", "tools")

# minecraft:chain -> minecraft:iron_chain (1.21.1 -> 26.3); NBT strings carry a
# u16 length prefix, so both the prefix and the bytes change.
CHAIN_OLD = b"\x00\x0fminecraft:chain"
CHAIN_NEW = b"\x00\x14minecraft:iron_chain"

# Slice 6: the jar's definitions name the library type `yungsapi:yung_jigsaw`;
# the packaged ones name this port's registered types, as slice 1 rewrites the
# small dungeon's.
STRUCT_TYPES = {
    "skeleton_dungeon": "betterdungeons:skeleton_dungeon",
    "zombie_dungeon": "betterdungeons:zombie_dungeon",
}


def prefixes() -> list[str]:
    out = []
    for fam in FAMILIES:
        out += [
            "data/betterdungeons/structure/%s/" % fam,
            "data/betterdungeons/worldgen/structure/%s.json" % fam,
            "data/betterdungeons/worldgen/structure_set/%ss.json" % fam,
            "data/betterdungeons/worldgen/template_pool/%s/" % fam,
            "data/betterdungeons/worldgen/template_pool/%s.json" % fam,
            "data/betterdungeons/worldgen/processor_list/%s/" % fam,
            "data/betterdungeons/loot_table/%s/" % fam,
            "data/betterdungeons/tags/worldgen/biome/has_structure/%s.json" % fam,
        ]
    return out


def selected(rel: str) -> bool:
    return any(rel == p.rstrip("/") and p.endswith(".json") or rel.startswith(p)
               for p in prefixes())


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def decode_nbt(raw: bytes) -> tuple[bytes, str]:
    """Return (payload, compression) for the jar's gzip/zlib/raw structure NBTs."""
    if raw[:2] == b"\x1f\x8b":
        return gzip.decompress(raw), "gzip"
    if raw[:1] not in (b"\x0a", b"\x08"):
        try:
            return zlib.decompress(raw), "zlib"
        except zlib.error:
            pass
    return raw, "raw"


def convert_spawns(raw: bytes) -> bytes:
    """1.21.1 `minCount`/`maxCount` -> 26.3 `count` in `spawn_overrides`.

    The pin's spawn loader parses `count` only (horizon-client-render
    `parse_entries`); the carry oracle kept the jar's pair, so each pack
    degenerated to one mob. Shape mirrors horizon-port-pack's own
    `spawner()` upgrade. No packs, no change (bytes preserved).
    """
    doc = json.loads(raw.decode("utf-8"))
    changed = False
    for category in (doc.get("spawn_overrides") or {}).values():
        for entry in category.get("spawns", []):
            if "minCount" in entry and "maxCount" in entry:
                lo = entry.pop("minCount")
                hi = entry.pop("maxCount")
                entry["count"] = (
                    lo
                    if lo == hi
                    else {
                        "type": "minecraft:uniform",
                        "min_inclusive": lo,
                        "max_inclusive": hi,
                    }
                )
                changed = True
    if not changed:
        return raw
    return json.dumps(doc, indent=2).encode("utf-8")


def plan() -> dict[str, tuple[bytes, str]]:
    """Every packaged file: its final bytes and the transform applied."""
    if not os.path.isdir(ORIGIN):
        raise SystemExit("no horizon-port-pack carry at %s" % ORIGIN)
    out = {}
    for base, _, names in os.walk(ORIGIN):
        for name in names:
            full = os.path.join(base, name)
            rel = os.path.relpath(full, ORIGIN).replace(os.sep, "/")
            if not selected(rel):
                continue
            data = open(full, "rb").read()
            transform = "verbatim (horizon-port-pack 26.3 carry)"
            if rel.endswith(".nbt"):
                decoded, compression = decode_nbt(data)
                if CHAIN_OLD in decoded:
                    n = decoded.count(CHAIN_OLD)
                    decoded = decoded.replace(CHAIN_OLD, CHAIN_NEW)
                    data = (gzip.compress(decoded, mtime=0) if compression == "gzip"
                            else zlib.compress(decoded) if compression == "zlib"
                            else decoded)
                    transform = "minecraft:chain -> minecraft:iron_chain (%d string)" % n
            stem = rel.rsplit("/", 1)[-1][:-len(".json")] if rel.endswith(".json") else None
            if stem in STRUCT_TYPES and "/worldgen/structure/" in rel:
                text = convert_spawns(data).decode("utf-8")
                marker = '"type": "yungsapi:yung_jigsaw"'
                if marker not in text:
                    raise SystemExit("%s no longer names yungsapi:yung_jigsaw" % rel)
                data = text.replace(marker, '"type": "%s"' % STRUCT_TYPES[stem], 1).encode("utf-8")
                transform = ("type rewritten to %s (own StructureType); spawn "
                             "counts in 26.3 count shape (slice 9)") % STRUCT_TYPES[stem]
            out[rel] = (data, transform)
    return out


def load_nbt(raw: bytes):
    sys.path.insert(0, os.path.abspath(EVIDENCE_TOOLS))
    import nbt_dump
    if raw[:2] == b"\x1f\x8b":
        raw = gzip.decompress(raw)
    elif raw[:1] not in (b"\x0a", b"\x08"):
        try:
            raw = zlib.decompress(raw)
        except zlib.error:
            pass
    reader = nbt_dump.Reader(raw)
    if reader.u1() != 10:
        raise ValueError("not a compound NBT")
    reader.string()
    return nbt_dump.payload(reader, 10)


def check_schema(files: dict[str, tuple[bytes, str]]) -> bool:
    """Every palette entry resolves in 26.3; no custom processor type survives."""
    sys.path.insert(0, os.path.abspath(EVIDENCE_TOOLS))
    status = True
    blocks = set(json.load(open(os.path.join(RES, "registries.json")))
                 ["minecraft:block"]["entries"])
    schemas = {name: entry["schema"]
               for name, entry in json.load(open(os.path.join(RES, "model-states.json"))).items()}

    def allowed(schema, name):
        kind = schema[name]
        if "named" in kind:
            return set(kind["named"])
        low, high = kind["integer"]
        return {str(value) for value in range(low, high + 1)}

    palettes = 0
    for rel, (data, _) in sorted(files.items()):
        if rel.endswith(".nbt"):
            decoded, _ = decode_nbt(data)
            if CHAIN_OLD in decoded:
                print("  %s still names minecraft:chain" % rel)
                status = False
            root = load_nbt(data)
            for entry in root.get("palette", []):
                palettes += 1
                name = entry["Name"]
                if name not in blocks:
                    print("  %s: %s is not in 26.3" % (rel, name))
                    status = False
                    continue
                schema = schemas.get(name)
                if schema is None:
                    print("  %s: %s has no state table" % (rel, name))
                    status = False
                    continue
                for key, value in (entry.get("Properties") or {}).items():
                    if key not in schema:
                        print("  %s: %s has no property %s" % (rel, name, key))
                        status = False
                    elif str(value) not in allowed(schema, key):
                        print("  %s: %s rejects %s=%s" % (rel, name, key, value))
                        status = False
        elif "/worldgen/structure/" in rel and rel.endswith(".json"):
            doc = json.loads(data)
            stem = rel.rsplit("/", 1)[-1][:-len(".json")]
            if doc.get("type") != STRUCT_TYPES.get(stem):
                print("  %s has type %r, not this port's registered type" % (rel, doc.get("type")))
                status = False
        elif "/worldgen/processor_list/" in rel and rel.endswith(".json"):
            for proc in json.loads(data).get("processors", []):
                kind = proc.get("processor_type", "")
                if kind != "minecraft:rule":
                    print("  %s still names unregistered processor %s" % (rel, kind))
                    status = False
    print("  %d palette entries, %d NBT templates, schema checked against 26.3"
          % (palettes, sum(1 for r in files if r.endswith(".nbt"))))
    return status


def main() -> int:
    files = plan()
    if "--check" in sys.argv:
        status = True
        try:
            manifest = json.load(open(MANIFEST))["files"]
        except FileNotFoundError:
            print("MISSING: no carry-new-manifest.json (the two families are not carried)")
            return 1
        for rel, (data, transform) in sorted(files.items()):
            record = manifest.get(rel)
            if record is None:
                print("MISSING in manifest: %s" % rel)
                status = False
                continue
            if record["sha256"] != sha256(data) or record["bytes"] != len(data):
                print("DRIFT: %s no longer matches the carry oracle" % rel)
                status = False
                continue
            full = os.path.join(PORT, rel)
            if not os.path.exists(full):
                print("ABSENT: %s" % rel)
                status = False
            elif open(full, "rb").read() != data:
                print("DIFFERS: %s" % rel)
                status = False
        for rel in sorted(set(manifest) - set(files)):
            print("STALE: %s is in the manifest and not in the carry" % rel)
            status = False
        status &= check_schema(files)
        print("NEW STRUCTURES CHECK:%s" % ("PASS" if status else "FAIL"))
        return 0 if status else 1

    manifest = {"origin": "horizon-port-pack check (pinned binary, 26.3 resources)",
                "families": list(FAMILIES), "files": {}}
    for rel, (data, transform) in sorted(files.items()):
        full = os.path.join(PORT, rel)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "wb") as f:
            f.write(data)
        manifest["files"][rel] = {"bytes": len(data), "sha256": sha256(data),
                                  "transform": transform}
    with open(MANIFEST, "w") as f:
        json.dump(manifest, f, indent=1, sort_keys=True)
        f.write("\n")
    print("carried %d files (%d bytes) for %s"
          % (len(files), sum(len(d) for d, _ in files.values()), ", ".join(FAMILIES)))
    if not check_schema(files):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
