#!/usr/bin/env python3
"""Verify SHA-256 integrity, file size limits, FK joins, and $100k scaling identities."""

from __future__ import annotations

import csv
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAX_FILE_BYTES = 45 * 1024 * 1024


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    manifest = json.loads((ROOT / "MANIFEST.json").read_text(encoding="utf-8"))
    files = manifest["files"]
    errors: list[str] = []

    for rel, info in sorted(files.items()):
        p = ROOT / rel
        if not p.exists():
            errors.append(f"MISSING: {rel}")
            continue
        sz = p.stat().st_size
        if sz != info["bytes"]:
            errors.append(f"SIZE MISMATCH: {rel} ({sz} != {info['bytes']})")
        if sz > MAX_FILE_BYTES:
            errors.append(f"FILE TOO LARGE (>45 MiB): {rel} ({sz:,} bytes)")
        dig = sha256_file(p)
        if dig != info["sha256"]:
            errors.append(f"SHA256 MISMATCH: {rel}")

    sessions_root = ROOT / "data" / "sessions"
    for meta_path in sorted(sessions_root.rglob("session_meta.json")):
        sdir = meta_path.parent
        meta = json.loads(meta_path.read_text(encoding="utf-8"))
        alias = meta["session_alias"]
        orders = json.loads((sdir / "orders.json").read_text(encoding="utf-8"))
        fills = json.loads((sdir / "fills.json").read_text(encoding="utf-8"))
        positions = json.loads((sdir / "positions.json").read_text(encoding="utf-8"))

        order_ids = {o["internal_id"] for o in orders}
        for fl in fills:
            if fl["order_id"] not in order_ids:
                errors.append(f"{alias}: fill {fl['id']} references unknown order_id {fl['order_id']}")

        for pos in positions:
            if pos.get("qty") is not None and pos.get("market_price") is not None and pos.get("market_value") is not None:
                calc_mv = abs(float(pos["qty"]) * float(pos["market_price"]))
                obs_mv = abs(float(pos["market_value"]))
                if abs(calc_mv - obs_mv) > 0.25:
                    errors.append(f"{alias}: position {pos['symbol']} market_value mismatch ({calc_mv:.2f} vs {obs_mv:.2f})")

        if meta.get("normalized_to_usd_100k"):
            with (sdir / "portfolio_snapshots.csv").open("r", encoding="utf-8") as fh:
                rows = list(csv.DictReader(fh))
            if not rows:
                errors.append(f"{alias}: missing portfolio_snapshots.csv rows")
            else:
                eq0 = float(rows[0]["equity"])
                if abs(eq0 - 100_000.0) > 1.00:
                    errors.append(f"{alias}: first snapshot equity={eq0:.2f} != 100000.00")

    if errors:
        print(f"[FAIL] {len(errors)} integrity issue(s):")
        for e in errors:
            print(f"  - {e}")
        return 1

    print(f"[OK] Verified {len(files)} files (SHA-256, <45 MiB, FK joins, and $100k initial equity identities).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
