-- System-of-record schema, owned exclusively by `clearing-settlement` (database `settlement`).
-- `ledger_entries` is the append-only journal; `balances`/`trades` are derived. NUMERIC only, never floats.

CREATE TABLE IF NOT EXISTS balances (
    account_id BIGINT NOT NULL,
    asset       VARCHAR(32) NOT NULL,
    total       NUMERIC(30, 8) NOT NULL DEFAULT 0,
    available   NUMERIC(30, 8) NOT NULL DEFAULT 0,
    frozen      NUMERIC(30, 8) NOT NULL DEFAULT 0,
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (account_id, asset)
);

CREATE TABLE IF NOT EXISTS trades (
    trade_id         BIGINT PRIMARY KEY,
    symbol           VARCHAR(24) NOT NULL,
    price            NUMERIC(30, 8) NOT NULL,
    quantity         NUMERIC(30, 8) NOT NULL,
    fee              NUMERIC(30, 8) NOT NULL DEFAULT 0,
    maker_order_id   BIGINT NOT NULL,
    taker_order_id   BIGINT NOT NULL,
    maker_account_id BIGINT NOT NULL,
    taker_account_id BIGINT NOT NULL,
    executed_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_trades_symbol ON trades(symbol);

-- Append-only immutable journal (double-entry ledger).
CREATE TABLE IF NOT EXISTS ledger_entries (
    entry_id     BIGINT PRIMARY KEY,
    account_id   BIGINT NOT NULL,
    asset        VARCHAR(32) NOT NULL,
    debit        NUMERIC(30, 8) NOT NULL DEFAULT 0,
    credit       NUMERIC(30, 8) NOT NULL DEFAULT 0,
    reference    VARCHAR(64),
    reason       VARCHAR(32),
    timestamp_ns BIGINT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_ledger_account ON ledger_entries(account_id);

-- Transactional Outbox (Debezium CDC source): one row per accounting event,
-- written in the SAME transaction as ledger/trades/balances; `payload` is Confluent-framed
-- Avro (magic byte + schema id); column names match the Outbox Event Router SMT defaults.
CREATE TABLE IF NOT EXISTS outbox (
    id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    aggregatetype VARCHAR(64)  NOT NULL,
    aggregateid   VARCHAR(64)  NOT NULL,
    type          VARCHAR(128) NOT NULL,
    payload       BYTEA        NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    published_at  TIMESTAMPTZ,
    status        VARCHAR(16)  NOT NULL DEFAULT 'PENDING',
    retry_count   INT          NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS idx_outbox_status ON outbox(status, created_at);
