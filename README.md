# Whale Sniper Public Audit Dataset

Sanitized production data snapshot for independent bug auditing of the Hyperliquid L1 Whale Sniper data pipeline, monitor outputs, and execution sessions.

> **Algorithm Redaction Notice:** Per audit requirements, this repository contains **data artifacts only** (raw market and onchain cohort ledgers, decoded per-wallet engine outputs, black-box numeric series, simulation traces, alerts, normalized execution records, and scrubbed logs). All strategy source code, indicator formulas, rule specifications, configuration thresholds, and UI rule tooltips are intentionally omitted; the reviewer is assumed to know the core algorithm already.

- **Snapshot Timestamp (UTC):** `2026-12-18T07:24:52.454382+00:00`
- **Feature Store Revision:** `20073`
- **Last Settled Daily Bar (`16:00Z`):** `2026-12-17` (Daily Sweep Watermark: `2026-12-17`)

---

## Quick Start (Python 3 Standard Library Only)

```bash
# 1. Verify SHA-256 checksums, foreign-key joins, and $100k normalization identities:
python3 -B scripts/verify_bundle_integrity.py

# 2. Rebuild a queryable local SQLite database of the full L1 feature store:
python3 -B scripts/rebuild_l1_sqlite.py --output l1_feature_store.sqlite3
```

---

## Privacy & Normalization Conventions

1. **Public L1 Whale Addresses Preserved:** The `5,775` addresses under `data/l1_feature_store/` are public Hyperliquid L1 exchange addresses so cohort fills, funding, and clearinghouse NAV observations can be independently cross-checked against public L1 endpoints.
2. **Personal & Infrastructure Identifiers Redacted:** Personal wallet/agent addresses, brokerage account numbers/hashes, unrelated non-strategy holdings, operator usernames, internal cloud/host identifiers, and raw session/order/client/event IDs are redacted or replaced with deterministic sequential pseudonyms (`ord_*`, `brk_*`, `cloid_*`, `grp_*`, `evt_*`) that preserve all cross-table foreign-key joins.
3. **Linear `$100,000.00` Normalization on Live/Testnet Sessions:** For live and testnet sessions, all USD balances, fees, notionals, and asset/share quantities are linearly scaled by `k = 100000.0 / initial_portfolio_snapshot_equity` across tables, state snapshots, alerts, and logs so every normalized session starts at `$100,000.00` initial account equity. All market prices, timestamps, weights, leverages, ratios, and returns remain exact (`1.0x`), so `scaled_qty * price == scaled_notional` holds identically (fractional share counts in normalized US ETF live records reflect linear scaling of integer broker share lots). On `live_session4_us_etf`, `starting_equity_baseline` reflects initial managed liquid capital excluding encumbered non-strategy holdings under the same linear factor, and personal margin `buying_power` is redacted.

---

## Repository Layout & Neutral Data Dictionary

### 1. `data/l1_feature_store/` — Market Series, Public Whale Ledgers & Engine State

| File | Description & Schema Notes |
| --- | --- |
| `btc_candles_16z.csv` | Daily `16:00:00Z`-aligned BTC-PERP OHLCV candles (`bar_date`, `open_ts_ms`, `close_ts_ms`, `open`, `high`, `low`, `close`, `volume`, `is_complete`, `funding_rate_16z`). |
| `btc_candles_1h.csv` | Hourly BTC-PERP OHLCV candles (`open_ts_ms`, `close_ts_ms`, `bar_date`, `open`, `high`, `low`, `close`, `volume`, `is_complete`). |
| `btc_exchange_oi_daily.csv` | Daily exchange-wide BTC open interest snapshots (`bar_date`, `hl_btc_oi`, `hl_btc_oi_usd`, `btc_mark_px`, `observed_at_ms`). |
| `us_etf_daily.csv` | Daily US ETF price & distribution observations (`symbol`, `us_date`, `open_px`, `mid_1610z_px`, `high_px`, `low_px`, `pre_*`, `post_*`, `close_px`, `div_pct`, `is_complete`, `intraday_source`, `div_source`). |
| `wallets.csv` | Public L1 candidate wallet registry and ingestion sync watermarks (`address`, `hist_cap_usd`, `cur_av_usd`, `peak_av_usd`, `life_turnover`, leaderboard/qualification flags, fill/funding sync timestamps, settled/live BTC `szi`). |
| `wallet_jobs.csv`, `wallet_dirty.csv`, `wallet_funding_repairs.csv`, `wallet_epoch_fill_repairs.csv` | Collector job queue, dirty queue, and repair watermarks for auditing ingestion stalls or gaps. |
| `l1_daily_signals.csv` | Daily aggregated cohort book (`bar_date`, `active_wallets`, `long_wallets`, `short_wallets`, `admitted_pool_size`, `long_btc`, `short_btc`, `net_btc`, `gross_btc`, `ls_tilt`, `wallet_breadth`, `quality`). |
| `l1_hourly_signals.csv` | Hourly aggregated cohort book (`open_ts_ms`, `close_ts_ms`, `bar_date`, `is_settled_16z`, wallet counts, `long_btc`, `short_btc`, `net_btc`, `gross_btc`, `ls_tilt`). |
| `engine_wallet_summary.csv` | Decoded per-wallet incremental engine summary (`address`, `ordinal`, `eligible`, `recon_version`, `input_seq`, `input_digest`, churn state counters, daily/hourly contribution counts, `next_time_dep_ms`, `evaluated_at_ms`). |
| `raw_whale_ledgers/wallet_btc_fills.csv.gz` | Public L1 BTC fill records (`address`, `ts_ms`, `seq`, `px`, `sz`, `side`, `start_pos`, `end_pos`). |
| `raw_whale_ledgers/wallet_av_history.csv.gz` | Public L1 wallet account value & cumulative PnL history (`address`, `ts_ms`, `acct_val`, `perp_val`, `cum_pnl`). |
| `raw_whale_ledgers/wallet_daily_funding_szi.csv.gz` | Daily funding-derived BTC position observations (`address`, `bar_date`, `is_exact_16z`, `szi`, `settled_ts_ms`). |
| `raw_whale_ledgers/wallet_hourly_funding_szi.csv.gz` | Hourly funding-derived BTC position observations (`address`, `hour_ts_ms`, `szi`, `settled_ts_ms`). |
| `raw_whale_ledgers/wallet_live_hourly_szi.csv.gz` | Observed live hourly BTC positions (`address`, `hour_ts_ms`, `szi`, `observed_at_ms`). |
| `raw_whale_ledgers/wallet_spot_ubtc_daily.csv.gz` | Daily spot UBTC balance observations (`address`, `obs_date`, `obs_ts_ms`, `spot_ubtc`). |
| `raw_whale_ledgers/engine_wallet_daily_contrib.csv.gz` | Decoded per-wallet daily cohort contribution vector (`address`, `bar_ordinal`, `bar_date`, `szi`, `admitted`). |
| `raw_whale_ledgers/engine_wallet_hourly_contrib.csv.gz` | Decoded per-wallet hourly cohort contribution vector (`address`, `open_ts_ms`, `szi`, `admitted`). |
| `store_metadata.json` | Sanitized `input_meta`, `engine_meta`, `service_meta`, `worker_status` telemetry, and `health_alerts`. |
| `schema.sql` | Neutral SQLite DDL consumed by `scripts/rebuild_l1_sqlite.py`. |

### 2. `data/sniper_series/` — Black-Box Numeric Series, Simulations & Alerts

- `daily_16z_enriched_series.csv`: Daily `16:00Z` market/cohort series joined with computed dimensionless numeric scores, binary state flags, and per-bar guardrail numeric outputs (`guard_*`).
- `hourly_1h_enriched_series.csv`: Hourly `1H` market/cohort series with hourly computed numeric scores and binary state flags.
- `guardrail_1x_reference_trace.csv`: Daily reference equity/drawdown/weight trace used by the guardrail module.
- `simulations/`: Daily traces (`bar_date`, `equity`, `drawdown_pct`, `btc_norm_equity`, `weight`), bar-level event annotations (`action`, `side`, `price`, `leverage`, `btm_fired`), and trade/position ledgers for `session3_btc_perp` and `session4_us_etf` across horizons `full_l1`, `ytd_2026`, `d90`, and `live_paper`.
- `simulation_summaries.json`: Aggregate summary metrics across models and horizons.
- `alerts_and_sweeps/`: `sniper_alerts.csv`, `sniper_alert_state.json`, and `sweep_1604z_observability.json` (settlement watermarks and alert emission timestamps).

### 3. `data/sessions/` — Normalized Live & Historical Rehearsal Execution Records

| Session Alias | Strategy ID | Venue | Mode | Normalization | Orders / Fills | Signals | Risk Events | Event Deliveries |
| --- | --- | --- | --- | --- | ---: | ---: | ---: | ---: |
| `live_session3_btc_perp` | `btc_tilt_z_bottom_scout` | `hyperliquid_mainnet` | `live` | Yes ($100,000 initial equity) | 4 / 1 | 75 | 1 | 4,111 |
| `live_session4_us_etf` | `us_etf_tilt_z_bottom_scout` | `schwab_live` | `live` | Yes ($100,000 initial equity) | 6 / 5 | 2 | 2 | 4,111 |
| `testnet_session3_btc_perp` | `btc_tilt_z_bottom_scout` | `hyperliquid_testnet` | `live` | Yes ($100,000 initial equity) | 0 / 0 | 167 | 0 | 4,096 |
| `paper_session3_btc_perp` | `btc_tilt_z_bottom_scout` | `paper_100k` | `paper` | Native $100,000 paper | 0 / 0 | 45 | 0 | 0 |
| `paper_session4_us_etf` | `us_etf_tilt_z_bottom_scout` | `paper_100k` | `paper` | Native $100,000 paper | 13 / 13 | 7 | 3 | 4,096 |

Each session directory contains `session_meta.json`, `orders.csv`/`.json`, `fills.csv`/`.json`, `positions.csv`/`.json`, `portfolio_current.json`, `portfolio_daily_settlements.csv`, `portfolio_snapshots.csv`, `signals.csv`, `risk_events.json`, `strategy_state_snapshot.json`, `dashboard_numeric_series.json`, `event_deliveries_timeline.csv`, `event_deliveries_notable.json`, and `system_logs.csv`. On `live_session3_btc_perp` and `live_session4_us_etf`, unrelated personal non-strategy holdings/options in the same subaccount are omitted from `positions.{csv,json}`, which accounts for minor residual differences between `cash + sum(strategy_positions.market_value)` and total account `equity`/`gross_exposure` in `portfolio_current.json` and `portfolio_daily_settlements.csv`.

### 4. `data/logs/` — Sanitized Service Logs & Platform Alerts

- `hl_l1_worker.log`: Collector, incremental sync, parity check, and pacer telemetry logs.
- `trading_daemon_whale_sniper.log`, `strategy_service_whale_sniper.log`, `api_server_whale_sniper.log`: Filtered Whale Sniper runtime logs (container logs cover the active container lifecycle since the most recent container start; full earlier session timelines are preserved in `data/sessions/*/system_logs.csv`, `event_deliveries_notable.json`, and `platform_alerts_whale_sniper.json`).
- `platform_alerts_whale_sniper.json`: Filtered platform alert delivery records strictly for Whale Sniper sessions and L1 feeds.
