-- =========================================================================
-- SmartStock AI - Seed NIFTY 50 Stocks
-- =========================================================================

INSERT INTO stocks (symbol, exchange, name, sector, industry, market_cap_category) VALUES
-- IT
('TCS', 'NSE', 'Tata Consultancy Services Ltd', 'Information Technology', 'IT Services', 'LARGE'),
('INFY', 'NSE', 'Infosys Ltd', 'Information Technology', 'IT Services', 'LARGE'),
('WIPRO', 'NSE', 'Wipro Ltd', 'Information Technology', 'IT Services', 'LARGE'),
('HCLTECH', 'NSE', 'HCL Technologies Ltd', 'Information Technology', 'IT Services', 'LARGE'),
('TECHM', 'NSE', 'Tech Mahindra Ltd', 'Information Technology', 'IT Services', 'LARGE'),
('LTIM', 'NSE', 'LTIMindtree Ltd', 'Information Technology', 'IT Services', 'LARGE'),

-- Banking
('HDFCBANK', 'NSE', 'HDFC Bank Ltd', 'Financial Services', 'Banking', 'LARGE'),
('ICICIBANK', 'NSE', 'ICICI Bank Ltd', 'Financial Services', 'Banking', 'LARGE'),
('KOTAKBANK', 'NSE', 'Kotak Mahindra Bank Ltd', 'Financial Services', 'Banking', 'LARGE'),
('SBIN', 'NSE', 'State Bank of India', 'Financial Services', 'Banking', 'LARGE'),
('AXISBANK', 'NSE', 'Axis Bank Ltd', 'Financial Services', 'Banking', 'LARGE'),
('INDUSINDBK', 'NSE', 'IndusInd Bank Ltd', 'Financial Services', 'Banking', 'LARGE'),

-- Financial Services
('BAJFINANCE', 'NSE', 'Bajaj Finance Ltd', 'Financial Services', 'NBFC', 'LARGE'),
('BAJAJFINSV', 'NSE', 'Bajaj Finserv Ltd', 'Financial Services', 'Financial Services', 'LARGE'),
('SBILIFE', 'NSE', 'SBI Life Insurance Co Ltd', 'Financial Services', 'Insurance', 'LARGE'),
('HDFCLIFE', 'NSE', 'HDFC Life Insurance Co Ltd', 'Financial Services', 'Insurance', 'LARGE'),

-- Energy
('RELIANCE', 'NSE', 'Reliance Industries Ltd', 'Energy', 'Conglomerate', 'LARGE'),
('ONGC', 'NSE', 'Oil and Natural Gas Corporation Ltd', 'Energy', 'Oil & Gas', 'LARGE'),
('NTPC', 'NSE', 'NTPC Ltd', 'Energy', 'Power', 'LARGE'),
('POWERGRID', 'NSE', 'Power Grid Corporation of India Ltd', 'Energy', 'Power', 'LARGE'),
('ADANIENT', 'NSE', 'Adani Enterprises Ltd', 'Energy', 'Conglomerate', 'LARGE'),
('ADANIPORTS', 'NSE', 'Adani Ports and SEZ Ltd', 'Services', 'Infrastructure', 'LARGE'),

-- FMCG
('HINDUNILVR', 'NSE', 'Hindustan Unilever Ltd', 'FMCG', 'FMCG', 'LARGE'),
('ITC', 'NSE', 'ITC Ltd', 'FMCG', 'FMCG', 'LARGE'),
('NESTLEIND', 'NSE', 'Nestle India Ltd', 'FMCG', 'FMCG', 'LARGE'),
('TATACONSUM', 'NSE', 'Tata Consumer Products Ltd', 'FMCG', 'FMCG', 'LARGE'),
('BRITANNIA', 'NSE', 'Britannia Industries Ltd', 'FMCG', 'FMCG', 'LARGE'),

-- Auto
('TATAMOTORS', 'NSE', 'Tata Motors Ltd', 'Automobile', 'Auto', 'LARGE'),
('MARUTI', 'NSE', 'Maruti Suzuki India Ltd', 'Automobile', 'Auto', 'LARGE'),
('M&M', 'NSE', 'Mahindra & Mahindra Ltd', 'Automobile', 'Auto', 'LARGE'),
('BAJAJ-AUTO', 'NSE', 'Bajaj Auto Ltd', 'Automobile', 'Auto', 'LARGE'),
('EICHERMOT', 'NSE', 'Eicher Motors Ltd', 'Automobile', 'Auto', 'LARGE'),
('HEROMOTOCO', 'NSE', 'Hero MotoCorp Ltd', 'Automobile', 'Auto', 'LARGE'),

-- Pharma
('SUNPHARMA', 'NSE', 'Sun Pharmaceutical Industries Ltd', 'Healthcare', 'Pharma', 'LARGE'),
('DRREDDY', 'NSE', 'Dr Reddys Laboratories Ltd', 'Healthcare', 'Pharma', 'LARGE'),
('CIPLA', 'NSE', 'Cipla Ltd', 'Healthcare', 'Pharma', 'LARGE'),
('APOLLOHOSP', 'NSE', 'Apollo Hospitals Enterprise Ltd', 'Healthcare', 'Hospitals', 'LARGE'),
('DIVISLAB', 'NSE', 'Divis Laboratories Ltd', 'Healthcare', 'Pharma', 'LARGE'),

-- Metals & Mining
('TATASTEEL', 'NSE', 'Tata Steel Ltd', 'Materials', 'Steel', 'LARGE'),
('JSWSTEEL', 'NSE', 'JSW Steel Ltd', 'Materials', 'Steel', 'LARGE'),
('HINDALCO', 'NSE', 'Hindalco Industries Ltd', 'Materials', 'Aluminium', 'LARGE'),
('COALINDIA', 'NSE', 'Coal India Ltd', 'Materials', 'Mining', 'LARGE'),

-- Telecom
('BHARTIARTL', 'NSE', 'Bharti Airtel Ltd', 'Telecom', 'Telecom', 'LARGE'),

-- Cement
('ULTRACEMCO', 'NSE', 'UltraTech Cement Ltd', 'Materials', 'Cement', 'LARGE'),
('GRASIM', 'NSE', 'Grasim Industries Ltd', 'Materials', 'Cement', 'LARGE'),

-- Others
('ASIANPAINT', 'NSE', 'Asian Paints Ltd', 'Materials', 'Paints', 'LARGE'),
('TITAN', 'NSE', 'Titan Company Ltd', 'Consumer Discretionary', 'Jewellery', 'LARGE'),
('WIPRO', 'NSE', 'Wipro Ltd', 'Information Technology', 'IT Services', 'LARGE'),
('LT', 'NSE', 'Larsen & Toubro Ltd', 'Industrials', 'Infrastructure', 'LARGE'),
('BPCL', 'NSE', 'Bharat Petroleum Corp Ltd', 'Energy', 'Oil & Gas', 'LARGE'),
('UPL', 'NSE', 'UPL Ltd', 'Materials', 'Agrochemicals', 'LARGE')
ON CONFLICT (symbol, exchange) DO NOTHING;

-- Insert default app configuration
INSERT INTO app_config (key, value, description) VALUES
('market.trading_start', '09:15', 'Indian market trading start time IST'),
('market.trading_end', '15:30', 'Indian market trading end time IST'),
('analysis.cache_ttl_minutes', '30', 'AI analysis cache TTL'),
('analysis.max_daily_free', '10', 'Max free analyses per user per day'),
('system.maintenance_mode', 'false', 'System maintenance mode flag')
ON CONFLICT (key) DO NOTHING;
