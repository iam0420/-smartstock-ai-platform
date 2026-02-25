-- =========================================================================
-- SmartStock AI - Base Database Schema
-- Version: 1.0
-- Description: Core tables for users, stocks, and system configuration
-- =========================================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- =========================================================================
-- USER MODULE
-- =========================================================================

CREATE TABLE users (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email           VARCHAR(255) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL,
    full_name       VARCHAR(255) NOT NULL,
    phone           VARCHAR(20),
    role            VARCHAR(50) NOT NULL DEFAULT 'USER',
    status          VARCHAR(50) NOT NULL DEFAULT 'ACTIVE',
    email_verified  BOOLEAN NOT NULL DEFAULT FALSE,
    avatar_url      VARCHAR(500),
    preferences     JSONB DEFAULT '{}',
    last_login_at   TIMESTAMP WITH TIME ZONE,
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    version         BIGINT NOT NULL DEFAULT 0
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_status ON users(status);

CREATE TABLE refresh_tokens (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token           VARCHAR(500) NOT NULL UNIQUE,
    device_info     VARCHAR(500),
    expires_at      TIMESTAMP WITH TIME ZONE NOT NULL,
    revoked         BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_refresh_tokens_user ON refresh_tokens(user_id);
CREATE INDEX idx_refresh_tokens_token ON refresh_tokens(token);

-- =========================================================================
-- STOCK MODULE
-- =========================================================================

CREATE TABLE stocks (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    symbol          VARCHAR(20) NOT NULL,
    exchange        VARCHAR(10) NOT NULL,  -- NSE or BSE
    name            VARCHAR(255) NOT NULL,
    sector          VARCHAR(100),
    industry        VARCHAR(100),
    market_cap      BIGINT,
    market_cap_category VARCHAR(20), -- LARGE, MID, SMALL, MICRO
    isin            VARCHAR(20),
    listed          BOOLEAN NOT NULL DEFAULT TRUE,
    metadata        JSONB DEFAULT '{}',
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    UNIQUE(symbol, exchange)
);

CREATE INDEX idx_stocks_symbol ON stocks(symbol);
CREATE INDEX idx_stocks_exchange ON stocks(exchange);
CREATE INDEX idx_stocks_sector ON stocks(sector);
CREATE INDEX idx_stocks_name_trgm ON stocks USING gin(name gin_trgm_ops);

CREATE TABLE stock_prices (
    id              BIGSERIAL PRIMARY KEY,
    stock_id        UUID NOT NULL REFERENCES stocks(id),
    date            DATE NOT NULL,
    open            DECIMAL(12, 2),
    high            DECIMAL(12, 2),
    low             DECIMAL(12, 2),
    close           DECIMAL(12, 2) NOT NULL,
    adj_close       DECIMAL(12, 2),
    volume          BIGINT,
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    UNIQUE(stock_id, date)
);

CREATE INDEX idx_stock_prices_stock_date ON stock_prices(stock_id, date DESC);

CREATE TABLE stock_fundamentals (
    id                      UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    stock_id                UUID NOT NULL REFERENCES stocks(id),
    pe_ratio                DECIMAL(10, 2),
    pb_ratio                DECIMAL(10, 2),
    roe                     DECIMAL(10, 2),
    roce                    DECIMAL(10, 2),
    debt_to_equity          DECIMAL(10, 2),
    current_ratio           DECIMAL(10, 2),
    dividend_yield          DECIMAL(10, 2),
    eps                     DECIMAL(12, 2),
    book_value              DECIMAL(12, 2),
    face_value              DECIMAL(10, 2),
    revenue                 BIGINT,
    net_profit              BIGINT,
    promoter_holding        DECIMAL(5, 2),
    revenue_growth_yoy      DECIMAL(10, 2),
    profit_growth_yoy       DECIMAL(10, 2),
    operating_margin        DECIMAL(10, 2),
    net_margin              DECIMAL(10, 2),
    free_cash_flow          BIGINT,
    data_source             VARCHAR(50),
    fetched_at              TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    created_at              TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at              TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    UNIQUE(stock_id)
);

CREATE INDEX idx_stock_fundamentals_stock ON stock_fundamentals(stock_id);

-- =========================================================================
-- ANALYSIS MODULE
-- =========================================================================

CREATE TABLE stock_analyses (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    stock_id            UUID NOT NULL REFERENCES stocks(id),
    user_id             UUID REFERENCES users(id),
    analysis_type       VARCHAR(50) NOT NULL, -- FULL, FUNDAMENTAL, TECHNICAL, QUICK
    overall_score       DECIMAL(3, 1),  -- 0-10 scale
    signal              VARCHAR(20),     -- STRONG_BUY, BUY, HOLD, SELL, STRONG_SELL
    confidence          DECIMAL(3, 2),   -- 0-1 scale
    fundamental_score   DECIMAL(3, 1),
    technical_score     DECIMAL(3, 1),
    sentiment_score     DECIMAL(3, 1),
    risk_level          VARCHAR(20),     -- LOW, MODERATE, HIGH, VERY_HIGH
    summary             TEXT,
    detailed_analysis   JSONB NOT NULL,
    key_factors         JSONB,           -- Array of key factors
    risks               JSONB,           -- Array of identified risks
    catalysts           JSONB,           -- Array of potential catalysts
    price_targets       JSONB,           -- { low, mid, high }
    ai_model            VARCHAR(50),
    tokens_used         INTEGER,
    processing_time_ms  BIGINT,
    expires_at          TIMESTAMP WITH TIME ZONE,
    created_at          TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_analyses_stock ON stock_analyses(stock_id, created_at DESC);
CREATE INDEX idx_analyses_user ON stock_analyses(user_id, created_at DESC);
CREATE INDEX idx_analyses_signal ON stock_analyses(signal);

-- =========================================================================
-- WATCHLIST MODULE
-- =========================================================================

CREATE TABLE watchlists (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name            VARCHAR(100) NOT NULL,
    description     VARCHAR(500),
    is_default      BOOLEAN NOT NULL DEFAULT FALSE,
    sort_order      INTEGER NOT NULL DEFAULT 0,
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_watchlists_user ON watchlists(user_id);

CREATE TABLE watchlist_items (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    watchlist_id    UUID NOT NULL REFERENCES watchlists(id) ON DELETE CASCADE,
    stock_id        UUID NOT NULL REFERENCES stocks(id),
    added_price     DECIMAL(12, 2),
    notes           VARCHAR(500),
    sort_order      INTEGER NOT NULL DEFAULT 0,
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    UNIQUE(watchlist_id, stock_id)
);

CREATE INDEX idx_watchlist_items_watchlist ON watchlist_items(watchlist_id);

-- =========================================================================
-- PORTFOLIO MODULE
-- =========================================================================

CREATE TABLE portfolios (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name            VARCHAR(100) NOT NULL,
    description     VARCHAR(500),
    is_default      BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_portfolios_user ON portfolios(user_id);

CREATE TABLE portfolio_holdings (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    portfolio_id    UUID NOT NULL REFERENCES portfolios(id) ON DELETE CASCADE,
    stock_id        UUID NOT NULL REFERENCES stocks(id),
    quantity        DECIMAL(12, 4) NOT NULL,
    avg_buy_price   DECIMAL(12, 2) NOT NULL,
    buy_date        DATE,
    notes           VARCHAR(500),
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    UNIQUE(portfolio_id, stock_id)
);

CREATE INDEX idx_holdings_portfolio ON portfolio_holdings(portfolio_id);

CREATE TABLE portfolio_transactions (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    portfolio_id    UUID NOT NULL REFERENCES portfolios(id) ON DELETE CASCADE,
    stock_id        UUID NOT NULL REFERENCES stocks(id),
    type            VARCHAR(10) NOT NULL, -- BUY or SELL
    quantity        DECIMAL(12, 4) NOT NULL,
    price           DECIMAL(12, 2) NOT NULL,
    fees            DECIMAL(12, 2) DEFAULT 0,
    transaction_date DATE NOT NULL,
    notes           VARCHAR(500),
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_transactions_portfolio ON portfolio_transactions(portfolio_id, transaction_date DESC);

-- =========================================================================
-- NEWS & SENTIMENT MODULE
-- =========================================================================

CREATE TABLE news_articles (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title           VARCHAR(500) NOT NULL,
    description     TEXT,
    content         TEXT,
    url             VARCHAR(1000) NOT NULL UNIQUE,
    source          VARCHAR(100),
    author          VARCHAR(255),
    image_url       VARCHAR(1000),
    published_at    TIMESTAMP WITH TIME ZONE,
    sentiment_score DECIMAL(3, 2), -- -1 to +1
    sentiment_label VARCHAR(20),   -- POSITIVE, NEGATIVE, NEUTRAL
    relevance_score DECIMAL(3, 2),
    categories      VARCHAR(255)[],
    stock_symbols   VARCHAR(20)[],
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_news_published ON news_articles(published_at DESC);
CREATE INDEX idx_news_symbols ON news_articles USING gin(stock_symbols);
CREATE INDEX idx_news_sentiment ON news_articles(sentiment_label);

-- =========================================================================
-- ALERTS MODULE
-- =========================================================================

CREATE TABLE alerts (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    stock_id        UUID NOT NULL REFERENCES stocks(id),
    alert_type      VARCHAR(50) NOT NULL, -- PRICE_ABOVE, PRICE_BELOW, VOLUME_SPIKE, ANALYSIS_UPDATE
    condition_value DECIMAL(12, 2),
    condition_json  JSONB,
    message         VARCHAR(500),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    is_triggered    BOOLEAN NOT NULL DEFAULT FALSE,
    triggered_at    TIMESTAMP WITH TIME ZONE,
    channel         VARCHAR(20) NOT NULL DEFAULT 'PUSH', -- PUSH, EMAIL, SMS
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_alerts_user ON alerts(user_id, is_active);
CREATE INDEX idx_alerts_stock ON alerts(stock_id, is_active);

-- =========================================================================
-- SYSTEM TABLES
-- =========================================================================

CREATE TABLE ai_usage_log (
    id              BIGSERIAL PRIMARY KEY,
    user_id         UUID REFERENCES users(id),
    model           VARCHAR(50) NOT NULL,
    prompt_tokens   INTEGER NOT NULL,
    completion_tokens INTEGER NOT NULL,
    total_tokens    INTEGER NOT NULL,
    estimated_cost  DECIMAL(8, 6),
    endpoint        VARCHAR(100),
    created_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_ai_usage_user ON ai_usage_log(user_id, created_at DESC);
CREATE INDEX idx_ai_usage_date ON ai_usage_log(created_at DESC);

CREATE TABLE app_config (
    key             VARCHAR(100) PRIMARY KEY,
    value           TEXT NOT NULL,
    description     VARCHAR(500),
    updated_at      TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- =========================================================================
-- FUNCTIONS & TRIGGERS
-- =========================================================================

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply trigger to all relevant tables
DO $$
DECLARE
    t text;
BEGIN
    FOR t IN
        SELECT table_name
        FROM information_schema.columns
        WHERE column_name = 'updated_at'
          AND table_schema = 'public'
          AND table_name != 'app_config'
    LOOP
        EXECUTE format('
            CREATE TRIGGER trigger_update_%I_updated_at
            BEFORE UPDATE ON %I
            FOR EACH ROW
            EXECUTE FUNCTION update_updated_at_column()',
            t, t);
    END LOOP;
END $$;
