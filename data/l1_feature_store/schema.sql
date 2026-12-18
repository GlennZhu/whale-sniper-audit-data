-- Neutral SQLite schema for Whale Sniper L1 Feature Store audit archive.
PRAGMA foreign_keys = OFF;

CREATE TABLE IF NOT EXISTS btc_candles_16z (
    bar_date TEXT PRIMARY KEY,
    open_ts_ms INTEGER NOT NULL,
    close_ts_ms INTEGER NOT NULL,
    open REAL NOT NULL,
    high REAL NOT NULL,
    low REAL NOT NULL,
    close REAL NOT NULL,
    volume REAL NOT NULL,
    is_complete INTEGER NOT NULL,
    funding_rate_16z REAL
);

CREATE TABLE IF NOT EXISTS btc_candles_1h (
    open_ts_ms INTEGER PRIMARY KEY,
    close_ts_ms INTEGER NOT NULL,
    bar_date TEXT NOT NULL,
    open REAL NOT NULL,
    high REAL NOT NULL,
    low REAL NOT NULL,
    close REAL NOT NULL,
    volume REAL NOT NULL,
    is_complete INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS btc_exchange_oi_daily (
    bar_date TEXT PRIMARY KEY,
    hl_btc_oi REAL NOT NULL,
    hl_btc_oi_usd REAL NOT NULL,
    btc_mark_px REAL NOT NULL,
    observed_at_ms INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS us_etf_daily (
    symbol TEXT NOT NULL,
    us_date TEXT NOT NULL,
    open_px REAL,
    mid_1610z_px REAL,
    high_px REAL,
    low_px REAL,
    pre_high_px REAL,
    pre_low_px REAL,
    post_high_px REAL,
    post_low_px REAL,
    close_px REAL,
    div_pct REAL,
    is_complete INTEGER NOT NULL,
    intraday_source TEXT,
    div_source TEXT,
    PRIMARY KEY (symbol, us_date)
);

CREATE TABLE IF NOT EXISTS wallets (
    address TEXT PRIMARY KEY,
    hist_cap_usd REAL NOT NULL DEFAULT 0.0,
    cur_av_usd REAL NOT NULL DEFAULT 0.0,
    peak_av_usd REAL NOT NULL DEFAULT 0.0,
    life_turnover REAL NOT NULL DEFAULT 0.0,
    on_leaderboard INTEGER NOT NULL DEFAULT 1,
    ever_on_leaderboard INTEGER NOT NULL DEFAULT 1,
    ever_qualified INTEGER NOT NULL DEFAULT 0,
    cur_btc_szi REAL NOT NULL DEFAULT 0.0,
    is_complete_lifetime INTEGER NOT NULL DEFAULT 0,
    complete_fills_until_ms INTEGER NOT NULL DEFAULT 0,
    fills_synced_to_ms INTEGER NOT NULL DEFAULT 0,
    funding_backfilled INTEGER NOT NULL DEFAULT 0,
    hourly_funding_backfilled INTEGER NOT NULL DEFAULT 0,
    funding_synced_to_ms INTEGER NOT NULL DEFAULT 0,
    exact_16z_since_bar TEXT NOT NULL DEFAULT '',
    settled_16z_bar TEXT NOT NULL DEFAULT '',
    all_coins_max_comp_bar TEXT NOT NULL DEFAULT '',
    nav_synced_at_ms INTEGER NOT NULL DEFAULT 0,
    position_synced_at_ms INTEGER NOT NULL DEFAULT 0,
    first_seen_at_ms INTEGER NOT NULL DEFAULT 0,
    live_btc_szi REAL,
    live_pos_observed_at_ms INTEGER NOT NULL DEFAULT 0,
    ch_av_usd REAL
);

CREATE TABLE IF NOT EXISTS wallet_jobs (
    kind TEXT NOT NULL,
    address TEXT NOT NULL,
    version TEXT NOT NULL,
    cursor_ms INTEGER NOT NULL DEFAULT 0,
    state TEXT NOT NULL,
    attempts INTEGER NOT NULL DEFAULT 0,
    consecutive_failures INTEGER NOT NULL DEFAULT 0,
    last_progress_ms INTEGER NOT NULL DEFAULT 0,
    next_attempt_at_ms INTEGER NOT NULL DEFAULT 0,
    last_error TEXT,
    updated_at_ms INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (kind, address, version)
);

CREATE TABLE IF NOT EXISTS wallet_dirty (
    address TEXT PRIMARY KEY,
    dirty_seq INTEGER NOT NULL,
    reason TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS wallet_funding_repairs (
    address TEXT NOT NULL,
    version TEXT NOT NULL,
    cursor_ms INTEGER NOT NULL,
    done INTEGER NOT NULL,
    PRIMARY KEY (address, version)
);

CREATE TABLE IF NOT EXISTS wallet_epoch_fill_repairs (
    address TEXT NOT NULL,
    version TEXT NOT NULL,
    done INTEGER NOT NULL,
    PRIMARY KEY (address, version)
);

CREATE TABLE IF NOT EXISTS wallet_btc_fills (
    address TEXT NOT NULL,
    ts_ms INTEGER NOT NULL,
    seq INTEGER NOT NULL,
    px REAL NOT NULL,
    sz REAL NOT NULL,
    side TEXT NOT NULL,
    start_pos REAL NOT NULL,
    end_pos REAL NOT NULL,
    PRIMARY KEY (address, ts_ms, seq)
);

CREATE TABLE IF NOT EXISTS wallet_av_history (
    address TEXT NOT NULL,
    ts_ms INTEGER NOT NULL,
    acct_val REAL NOT NULL,
    perp_val REAL NOT NULL,
    cum_pnl REAL NOT NULL,
    PRIMARY KEY (address, ts_ms)
);

CREATE TABLE IF NOT EXISTS wallet_daily_funding_szi (
    address TEXT NOT NULL,
    bar_date TEXT NOT NULL,
    is_exact_16z INTEGER NOT NULL,
    szi REAL NOT NULL,
    settled_ts_ms INTEGER NOT NULL,
    PRIMARY KEY (address, bar_date, is_exact_16z)
);

CREATE TABLE IF NOT EXISTS wallet_hourly_funding_szi (
    address TEXT NOT NULL,
    hour_ts_ms INTEGER NOT NULL,
    szi REAL NOT NULL,
    settled_ts_ms INTEGER NOT NULL,
    PRIMARY KEY (address, hour_ts_ms)
);

CREATE TABLE IF NOT EXISTS wallet_live_hourly_szi (
    address TEXT NOT NULL,
    hour_ts_ms INTEGER NOT NULL,
    szi REAL NOT NULL,
    observed_at_ms INTEGER NOT NULL,
    PRIMARY KEY (address, hour_ts_ms)
);

CREATE TABLE IF NOT EXISTS wallet_spot_ubtc_daily (
    address TEXT NOT NULL,
    obs_date TEXT NOT NULL,
    obs_ts_ms INTEGER NOT NULL,
    spot_ubtc REAL NOT NULL,
    PRIMARY KEY (address, obs_date)
);

CREATE TABLE IF NOT EXISTS l1_daily_signals (
    bar_date TEXT PRIMARY KEY,
    active_wallets INTEGER NOT NULL,
    long_wallets INTEGER NOT NULL,
    short_wallets INTEGER NOT NULL,
    admitted_pool_size INTEGER NOT NULL,
    long_btc REAL NOT NULL,
    short_btc REAL NOT NULL,
    net_btc REAL NOT NULL,
    gross_btc REAL NOT NULL,
    ls_tilt REAL,
    wallet_breadth REAL,
    quality TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS l1_hourly_signals (
    open_ts_ms INTEGER PRIMARY KEY,
    close_ts_ms INTEGER NOT NULL,
    bar_date TEXT NOT NULL,
    is_settled_16z INTEGER NOT NULL,
    active_wallets INTEGER NOT NULL,
    long_wallets INTEGER NOT NULL,
    short_wallets INTEGER NOT NULL,
    admitted_pool_size INTEGER NOT NULL,
    long_btc REAL NOT NULL,
    short_btc REAL NOT NULL,
    net_btc REAL NOT NULL,
    gross_btc REAL NOT NULL,
    ls_tilt REAL
);

CREATE TABLE IF NOT EXISTS engine_wallet_summary (
    address TEXT PRIMARY KEY,
    ordinal INTEGER NOT NULL,
    eligible INTEGER NOT NULL,
    recon_version TEXT NOT NULL,
    input_seq INTEGER NOT NULL,
    input_digest TEXT NOT NULL,
    churn_through_bar TEXT NOT NULL,
    churn_has_prev_obs INTEGER NOT NULL,
    churn_prev_szi REAL NOT NULL,
    churn_cum_abs_szi REAL NOT NULL,
    churn_cum_diff_szi REAL NOT NULL,
    churn_active_days INTEGER NOT NULL,
    churn_flip_days INTEGER NOT NULL,
    daily_contrib_bars INTEGER NOT NULL,
    hourly_base_ms INTEGER NOT NULL,
    hourly_contrib_bars INTEGER NOT NULL,
    next_time_dep_ms INTEGER NOT NULL,
    evaluated_at_ms INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS engine_wallet_daily_contrib (
    address TEXT NOT NULL,
    bar_ordinal INTEGER NOT NULL,
    bar_date TEXT NOT NULL,
    szi REAL NOT NULL,
    admitted INTEGER NOT NULL,
    PRIMARY KEY (address, bar_ordinal)
);

CREATE TABLE IF NOT EXISTS engine_wallet_hourly_contrib (
    address TEXT NOT NULL,
    open_ts_ms INTEGER NOT NULL,
    szi REAL NOT NULL,
    admitted INTEGER NOT NULL,
    PRIMARY KEY (address, open_ts_ms)
);
