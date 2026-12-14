#!/usr/bin/env python3
"""Binary-patch retoc legacy DA_BuildPieceCatalogue_Default for ChestButler.

Inserts DA_ChestButler package & asset FNames into .uasset NameMap, appends
SoftObject ref to the Storage (Armazenamento) collection containing
BUILDPIECE_Chest_Small, and appends ChestButler_AshChest_v1 to
AllPiecesInCatalogue in .uexp.
"""
from __future__ import annotations

import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent / "RSDWCustomBuilds" / "Tools"))
from ue_namemap_hash import generate_hash, namemap_entry_bytes  # noqa: E402

BUTLER_PKG = "/Game/Gameplay/BaseBuilding_New/BuildingPieces/ChestButler/DA_ChestButler"
BUTLER_ASSET = "DA_ChestButler"
BUTLER_PERSIST = "ChestButler_AshChest_v1"

CHEST_PKG = "/Game/Gameplay/BaseBuilding/Data/BuildingPieces/Furniture/Storage/BUILDPIECE_Chest_Small"
CHEST_ASSET = "BUILDPIECE_Chest_Small"

NAME_MAP_START = 318
NAME_COUNT_OFFS = (138, 226)
EXPORT_NAME_COUNT_OFF = 302
EXPORT_BOUNDARY_ANCHOR = b"/Script/CoreUObject"
FILE_OFFSET_FIELDS = (44, 150, 166, 174, 182, 190, 198, 274, 298)
IMPORT_COUNT_OFF = 170
IMPORT_OFFSET_OFF = 174
IMPORT_ENTRY_SIZE = 32
BULK_DATA_START_OFF = 278


def fstr_bytes(text: str) -> bytes:
    raw = text.encode("utf-8") + b"\x00"
    return struct.pack("<i", len(raw)) + raw


def read_fstring(data: bytes, off: int) -> tuple[str, int]:
    ln = struct.unpack_from("<i", data, off)[0]
    if ln == 0:
        return "", off + 4
    if ln < 0:
        ln = -ln
        end = off + 4 + ln * 2
        return data[off + 4 : end - 2].decode("utf-16-le"), end
    end = off + 4 + ln
    return data[off + 4 : end - 1].decode("utf-8"), end


def soft_elem(pkg_idx: int, asset_idx: int) -> bytes:
    return struct.pack("<IIIIi", pkg_idx, 0, asset_idx, 0, 0)


def parse_name_map(uasset: bytes) -> tuple[list[str], dict[str, int]]:
    count = struct.unpack_from("<i", uasset, NAME_COUNT_OFFS[0])[0]
    pos = NAME_MAP_START
    names: list[str] = []
    index: dict[str, int] = {}
    for i in range(count):
        s, pos = read_fstring(uasset, pos)
        pos += 4  # skip 4-byte FName hash
        names.append(s)
        index[s] = i
    return names, index


def find_export_boundary_insert(uasset: bytes) -> int:
    pos = uasset.find(EXPORT_BOUNDARY_ANCHOR)
    if pos < 4:
        raise SystemExit("ERROR: export boundary anchor not found in uasset name map")
    return pos - 4


def fix_preceding_name_hash(uasset: bytearray, insert_at: int) -> None:
    window = bytes(uasset[max(0, insert_at - 256) : insert_at])
    end = window.rfind(b"\x00")
    if end <= 0:
        return
    start = window.rfind(b"/Game", 0, end)
    if start < 0:
        start = window.rfind(b"DA_", 0, end)
    if start < 0:
        return
    try:
        name = window[start:end].decode("ascii")
    except UnicodeDecodeError:
        return
    if not name.isprintable():
        return
    struct.pack_into("<I", uasset, insert_at - 4, generate_hash(name))


def bump_tail_offsets(uasset: bytearray, insert_at: int, delta: int) -> None:
    old_len = len(uasset)
    for off in FILE_OFFSET_FIELDS:
        if off + 4 > old_len:
            continue
        v = struct.unpack_from("<i", uasset, off)[0]
        if insert_at <= v < old_len:
            struct.pack_into("<i", uasset, off, v + delta)


def bump_name_indices(uasset: bytearray, threshold: int, delta: int) -> None:
    if delta <= 0:
        return
    count = struct.unpack_from("<i", uasset, IMPORT_COUNT_OFF)[0]
    start = struct.unpack_from("<i", uasset, IMPORT_OFFSET_OFF)[0]
    if count <= 0 or count > 4096 or start <= 0 or start + count * IMPORT_ENTRY_SIZE > len(uasset):
        raise SystemExit(f"ERROR: implausible import map (count={count}, offset={start})")
    for i in range(count):
        base = start + i * IMPORT_ENTRY_SIZE
        for field_off in (0, 8, 20):
            off = base + field_off
            v = struct.unpack_from("<i", uasset, off)[0]
            if v >= threshold:
                struct.pack_into("<i", uasset, off, v + delta)


def bump_package_size_refs(uasset: bytearray, old_len: int, new_len: int) -> None:
    if old_len == new_len:
        return
    pat = struct.pack("<i", old_len)
    rep = struct.pack("<i", new_len)
    off = 0
    while off <= len(uasset) - 4:
        if uasset[off : off + 4] == pat:
            uasset[off : off + 4] = rep
        off += 1


def patch_uasset_names(uasset: bytearray, new_names: list[str]) -> None:
    if not new_names:
        return
    insert_at = find_export_boundary_insert(uasset)
    blob = b"".join(namemap_entry_bytes(n) for n in new_names)
    export_count = struct.unpack_from("<i", uasset, EXPORT_NAME_COUNT_OFF)[0]
    name_count = struct.unpack_from("<i", uasset, NAME_COUNT_OFFS[0])[0]
    old_pkg_len = len(uasset)

    fix_preceding_name_hash(uasset, insert_at)
    bump_tail_offsets(uasset, insert_at, len(blob))
    uasset[insert_at:insert_at] = blob
    bump_name_indices(uasset, export_count, len(new_names))
    bump_package_size_refs(uasset, old_pkg_len, len(uasset))

    new_export = export_count + len(new_names)
    new_name = name_count + len(new_names)
    struct.pack_into("<i", uasset, EXPORT_NAME_COUNT_OFF, new_export)
    for off in NAME_COUNT_OFFS:
        struct.pack_into("<i", uasset, off, new_name)
    struct.pack_into("<i", uasset, 44, len(uasset))
    print(f"NameMap.insert@{export_count} +{len(new_names)} name(s); export_count {export_count} -> {new_export}")


def find_storage_array(uexp: bytes, names: list[str], chest_pkg_idx: int, chest_asset_idx: int) -> int:
    elem = soft_elem(chest_pkg_idx, chest_asset_idx)
    hit = uexp.find(elem)
    if hit < 4:
        raise SystemExit("ERROR: BUILDPIECE_Chest_Small SoftObject not found in uexp")
    cur = hit
    while cur >= 20:
        pi, pnum, ai, anum, sub = struct.unpack_from("<IIIIi", uexp, cur - 20)
        if pnum == 0 and anum == 0 and sub == 0 and 0 <= pi < len(names) and 0 <= ai < len(names) and names[pi].startswith("/Game/"):
            cur -= 20
        else:
            break
    arr_pos = cur - 4
    count = struct.unpack_from("<i", uexp, arr_pos)[0]
    if count <= 0 or count > 200:
        raise SystemExit(f"ERROR: implausible storage collection count {count} @ {arr_pos}")
    return arr_pos


def collection_has(uexp: bytes, arr_pos: int, pkg_idx: int) -> bool:
    count = struct.unpack_from("<i", uexp, arr_pos)[0]
    rel = arr_pos + 4
    for _ in range(count):
        if struct.unpack_from("<I", uexp, rel)[0] == pkg_idx:
            return True
        rel += 20
    return False


def find_all_pieces_tset(uexp: bytes) -> tuple[int, int, int]:
    if uexp[-4:] != b"\xc1\x83\x2a\x9e":
        raise SystemExit("ERROR: unexpected uexp PACKAGE_FILE_TAG trailer")
    target_end = len(uexp) - 8
    for pos in range(0, len(uexp) - 20):
        cnt = struct.unpack_from("<i", uexp, pos)[0]
        if 500 <= cnt <= 3000:
            try:
                off = pos + 4
                for _ in range(cnt):
                    ln = struct.unpack_from("<i", uexp, off)[0]
                    if ln <= 0 or ln > 256:
                        raise ValueError
                    end = off + 4 + ln
                    if end > target_end or uexp[end - 1] != 0:
                        raise ValueError
                    s = uexp[off + 4 : end - 1].decode("ascii")
                    if not s.isprintable():
                        raise ValueError
                    off = end
                if off == target_end:
                    return pos, cnt, off
            except Exception:
                pass
    raise SystemExit("ERROR: AllPiecesInCatalogue TSet<FString> not found in uexp")


def sync_uexp_serial_size(uasset: bytearray, old_uexp_size: int, new_uexp_size: int) -> None:
    if old_uexp_size == new_uexp_size:
        return
    old_serial = struct.pack("<q", old_uexp_size - 4)
    new_serial = struct.pack("<q", new_uexp_size - 4)
    hits = []
    off = 0
    while True:
        off = bytes(uasset).find(old_serial, off)
        if off < 0:
            break
        hits.append(off)
        off += 1
    if not hits:
        raise SystemExit(f"ERROR: SerialSize int64 ({old_uexp_size - 4}) not found in uasset")
    for off in hits:
        uasset[off : off + 8] = new_serial
    print(f"SerialSize: {old_uexp_size - 4} -> {new_uexp_size - 4} @ {hits}")


def sync_bulk_data_start(uasset: bytearray, serial_size: int) -> None:
    new_val = len(uasset) + serial_size
    struct.pack_into("<q", uasset, BULK_DATA_START_OFF, new_val)
    print(f"BulkDataStartOffset -> {new_val}")


def main() -> None:
    if len(sys.argv) != 5:
        print("Usage: patch_butler_catalogue.py <in.uasset> <in.uexp> <out.uasset> <out.uexp>")
        sys.exit(2)
    uasset_in, uexp_in, uasset_out, uexp_out = [Path(p) for p in sys.argv[1:5]]
    uasset = bytearray(uasset_in.read_bytes())
    uexp = bytearray(uexp_in.read_bytes())
    old_uexp_size = len(uexp)

    _, orig_index = parse_name_map(uasset)
    new_names = [n for n in (BUTLER_PKG, BUTLER_ASSET) if n not in orig_index]
    patch_uasset_names(uasset, new_names)

    names, name_index = parse_name_map(uasset)
    chest_pkg_idx = name_index[CHEST_PKG]
    chest_asset_idx = name_index[CHEST_ASSET]
    butler_pkg_idx = name_index[BUTLER_PKG]
    butler_asset_idx = name_index[BUTLER_ASSET]

    arr_pos = find_storage_array(uexp, names, chest_pkg_idx, chest_asset_idx)
    old_coll_count = struct.unpack_from("<i", uexp, arr_pos)[0]
    if not collection_has(uexp, arr_pos, butler_pkg_idx):
        insert = arr_pos + 4 + old_coll_count * 20
        uexp[insert:insert] = soft_elem(butler_pkg_idx, butler_asset_idx)
        struct.pack_into("<i", uexp, arr_pos, old_coll_count + 1)
        print(f"Storage collection @ {arr_pos}: count {old_coll_count} -> {old_coll_count + 1}")
    new_coll_count = struct.unpack_from("<i", uexp, arr_pos)[0]

    tset_pos, tset_count, tset_end = find_all_pieces_tset(uexp)
    if (BUTLER_PERSIST.encode("ascii") + b"\x00") not in uexp:
        uexp[tset_end:tset_end] = fstr_bytes(BUTLER_PERSIST)
        struct.pack_into("<i", uexp, tset_pos, tset_count + 1)
        print(f"AllPiecesInCatalogue @ {tset_pos}: count {tset_count} -> {tset_count + 1}")

    sync_uexp_serial_size(uasset, old_uexp_size, len(uexp))
    sync_bulk_data_start(uasset, len(uexp) - 4)

    # Self-validation
    expected_serial = len(uexp) - 4
    assert struct.pack("<q", expected_serial) in uasset, "SerialSize validation failed"
    assert new_coll_count > old_coll_count or collection_has(uexp, arr_pos, butler_pkg_idx), "Storage collection validation failed"
    assert (BUTLER_PERSIST.encode("ascii") + b"\x00") in uexp, "AllPiecesInCatalogue validation failed"
    assert struct.unpack_from("<q", uasset, BULK_DATA_START_OFF)[0] == len(uasset) + expected_serial, "BulkDataStartOffset validation failed"

    uasset_out.parent.mkdir(parents=True, exist_ok=True)
    uexp_out.parent.mkdir(parents=True, exist_ok=True)
    uasset_out.write_bytes(uasset)
    uexp_out.write_bytes(uexp)
    print(f"OK: wrote {uasset_out} ({len(uasset)} bytes) + {uexp_out} ({len(uexp)} bytes)")


if __name__ == "__main__":
    main()
