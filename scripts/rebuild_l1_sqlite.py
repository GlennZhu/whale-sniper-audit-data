#!/usr/bin/env python3
"""Rebuild a local SQLite database of the Whale Sniper L1 Feature Store from CSV / CSV.GZ files."""

from __future__ import annotations

import argparse
import csv
import gzip
from pathlib import Path
import sqlite3

ROOT = Path(__file__).resolve().parent.parent
L1_DIR = ROOT / "data" / "l1_feature_store"
RAW_DIR = L1_DIR / "raw_whale_ledgers"

PLAIN_TABLES = [
    "btc_candles_16z",
    "btc_candles_1h",
    "btc_exchange_oi_daily",
    "us_etf_daily",
    "wallets",
    "wallet_jobs",
    "wallet_dirty",
    "wallet_funding_repairs",
    "wallet_epoch_fill_repairs",
    "l1_daily_signals",
    "l1_hourly_signals",
    "engine_wallet_summary",
]

GZ_TABLES = [
    "wallet_btc_fills",
    "wallet_av_history",
    "wallet_daily_funding_szi",
    "wallet_hourly_funding_szi",
    "wallet_live_hourly_szi",
    "wallet_spot_ubtc_daily",
    "engine_wallet_daily_contrib",
    "engine_wallet_hourly_contrib",
]


def _load_csv(conn: sqlite3.Connection, table: str, fh) -> int:
    col_info = {
        row[1]: (str(row[2] or "").upper(), int(row[3] or 0))
        for row in conn.execute(f'PRAGMA table_info("{table}")').fetchall()
    }
    reader = csv.reader(fh)
    cols = next(reader)
    text_notnull = [
        ("TEXT" in col_info.get(c, ("", 0))[0] and col_info.get(c, ("", 0))[1] == 1)
        for c in cols
    ]
    placeholders = ", ".join("?" for _ in cols)
    col_list = ", ".join(f'"{c}"' for c in cols)
    sql = f'INSERT INTO "{table}" ({col_list}) VALUES ({placeholders})'
    total = 0
    batch = []
    for row in reader:
        parsed = [
            ("" if text_notnull[idx] else None) if v == "" else v
            for idx, v in enumerate(row)
        ]
        batch.append(parsed)
        if len(batch) >= 10000:
            conn.executemany(sql, batch)
            total += len(batch)
            batch.clear()
    if batch:
        conn.executemany(sql, batch)
        total += len(batch)
    return total


def _resolve_gz_files(table: str) -> list[Path]:
    single = RAW_DIR / f"{table}.csv.gz"
    if single.exists():
        return [single]
    return sorted(RAW_DIR.glob(f"{table}_part*.csv.gz"))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output",
        type=Path,
        default=ROOT / "l1_feature_store.sqlite3",
        help="Destination SQLite file path (default: ./l1_feature_store.sqlite3)",
    )
    args = parser.parse_args()
    if args.output.exists():
        args.output.unlink()

    conn = sqlite3.connect(args.output)
    conn.execute("PRAGMA journal_mode = WAL")
    conn.execute("PRAGMA synchronous = NORMAL")
    conn.executescript((L1_DIR / "schema.sql").read_text(encoding="utf-8"))

    with conn:
        for tbl in PLAIN_TABLES:
            p = L1_DIR / f"{tbl}.csv"
            with p.open("r", encoding="utf-8", newline="") as fh:
                n = _load_csv(conn, tbl, fh)
            print(f"Loaded {tbl:30s}: {n:>10,d} rows")
        for tbl in GZ_TABLES:
            files = _resolve_gz_files(tbl)
            n_total = 0
            for fp in files:
                with gzip.open(fp, "rt", encoding="utf-8", newline="") as fh:
                    n_total += _load_csv(conn, tbl, fh)
            print(f"Loaded {tbl:30s}: {n_total:>10,d} rows ({len(files)} file(s))")

    conn.close()
    print(f"Rebuilt SQLite store at: {args.output}")


if __name__ == "__main__":
    main()
