-- Market Data schema (TimescaleDB `market_data`), owned exclusively by `market-data-service`.
-- `ticks` is the append-only source of truth; OHLCV candles live in Redis and can be rebuilt via time_bucket().

CREATE EXTENSION IF NOT EXISTS timescaledb;

CREATE TABLE IF NOT EXISTS ticks (
    trade_id         BIGINT NOT NULL,
    symbol           VARCHAR(24) NOT NULL,
    price            NUMERIC(30, 8) NOT NULL,
    quantity         NUMERIC(30, 8) NOT NULL,
    timestamp_ns     BIGINT NOT NULL,
    ts               TIMESTAMPTZ NOT NULL,
    maker_order_id   BIGINT NOT NULL DEFAULT 0,
    taker_order_id   BIGINT NOT NULL DEFAULT 0,
    maker_account_id BIGINT NOT NULL DEFAULT 0,
    taker_account_id BIGINT NOT NULL DEFAULT 0
);

SELECT create_hypertable('ticks', 'ts', if_not_exists => TRUE);

CREATE UNIQUE INDEX IF NOT EXISTS idx_ticks_trade_ts ON ticks(trade_id, ts);
CREATE INDEX IF NOT EXISTS idx_ticks_symbol_ts ON ticks(symbol, ts DESC);
