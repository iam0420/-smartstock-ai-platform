package com.smartstock.modules.stock.infrastructure.external;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.smartstock.common.exception.ExternalServiceException;
import com.smartstock.modules.stock.domain.model.StockPrice;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import io.github.resilience4j.retry.annotation.Retry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.http.HttpHeaders;
import org.springframework.stereotype.Service;
import org.springframework.web.reactive.function.client.WebClient;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.*;
import java.util.stream.Collectors;

@Service
public class MarketDataService {

    private static final Logger log = LoggerFactory.getLogger(MarketDataService.class);
    private final WebClient yahooClient;
    private final ObjectMapper objectMapper;

    public MarketDataService(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
        this.yahooClient = WebClient.builder()
                .baseUrl("https://query1.finance.yahoo.com")
                .defaultHeader(HttpHeaders.USER_AGENT,
                    "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36")
                .defaultHeader(HttpHeaders.ACCEPT, "application/json")
                .codecs(config -> config.defaultCodecs().maxInMemorySize(5 * 1024 * 1024))
                .build();
    }

    @CircuitBreaker(name = "yahooFinance", fallbackMethod = "getQuoteFallback")
    @Retry(name = "yahooFinance")
    @Cacheable(value = "quotes", key = "#symbol", unless = "#result == null")
    public Map<String, Object> getQuote(String symbol) {
        log.info("Fetching live quote for {}", symbol);
        try {
            String response = yahooClient.get()
                    .uri("/v8/finance/chart/{symbol}?interval=1d&range=5d&includePrePost=false",
                         symbol + ".NS")
                    .retrieve()
                    .bodyToMono(String.class)
                    .timeout(Duration.ofSeconds(10))
                    .block();

            JsonNode root = objectMapper.readTree(response);
            JsonNode result = root.path("chart").path("result").get(0);
            JsonNode meta = result.path("meta");

            double price = meta.path("regularMarketPrice").asDouble(0);
            double prevClose = meta.path("chartPreviousClose").asDouble(0);
            double change = price - prevClose;
            double changePct = prevClose > 0 ? (change / prevClose) * 100 : 0;

            Map<String, Object> quote = new LinkedHashMap<>();
            quote.put("symbol", symbol);
            quote.put("price", round(price));
            quote.put("previousClose", round(prevClose));
            quote.put("change", round(change));
            quote.put("changePercent", round(changePct));
            quote.put("open", round(meta.path("regularMarketOpen").asDouble(0)));
            quote.put("dayHigh", round(meta.path("regularMarketDayHigh").asDouble(0)));
            quote.put("dayLow", round(meta.path("regularMarketDayLow").asDouble(0)));
            quote.put("volume", meta.path("regularMarketVolume").asLong(0));
            quote.put("fiftyTwoWeekHigh", round(meta.path("fiftyTwoWeekHigh").asDouble(0)));
            quote.put("fiftyTwoWeekLow", round(meta.path("fiftyTwoWeekLow").asDouble(0)));
            quote.put("exchange", "NSE");
            quote.put("currency", "INR");
            quote.put("marketState", meta.path("marketState").asText("CLOSED"));
            quote.put("timestamp", Instant.now().toString());

            log.info("Quote: {} = Rs.{} ({}%)", symbol, price, round(changePct));
            return quote;
        } catch (Exception e) {
            throw new ExternalServiceException("Yahoo Finance", "Failed: " + e.getMessage(), e);
        }
    }

    @SuppressWarnings("unused")
    public Map<String, Object> getQuoteFallback(String symbol, Throwable t) {
        log.warn("Fallback for {} - trying BSE", symbol);
        try {
            String response = yahooClient.get()
                    .uri("/v8/finance/chart/{symbol}?interval=1d&range=5d", symbol + ".BO")
                    .retrieve()
                    .bodyToMono(String.class)
                    .timeout(Duration.ofSeconds(10))
                    .block();
            JsonNode meta = objectMapper.readTree(response)
                    .path("chart").path("result").get(0).path("meta");
            double price = meta.path("regularMarketPrice").asDouble(0);
            double prev = meta.path("chartPreviousClose").asDouble(0);
            Map<String, Object> q = new LinkedHashMap<>();
            q.put("symbol", symbol);
            q.put("price", round(price));
            q.put("previousClose", round(prev));
            q.put("change", round(price - prev));
            q.put("changePercent", round(prev > 0 ? ((price - prev) / prev) * 100 : 0));
            q.put("exchange", "BSE");
            q.put("timestamp", Instant.now().toString());
            return q;
        } catch (Exception e) {
            Map<String, Object> err = new HashMap<>();
            err.put("symbol", symbol);
            err.put("error", "Data temporarily unavailable");
            return err;
        }
    }

    @CircuitBreaker(name = "yahooFinance", fallbackMethod = "getHistoricalPricesFallback")
    public List<StockPrice> getHistoricalPrices(UUID stockId, String symbol, int days) {
        log.info("Fetching {} days history for {}", days, symbol);
        try {
            String range = days <= 30 ? "1mo" : days <= 90 ? "3mo" : days <= 180 ? "6mo" : "1y";
            String response = yahooClient.get()
                    .uri("/v8/finance/chart/{symbol}?interval=1d&range={range}", symbol + ".NS", range)
                    .retrieve()
                    .bodyToMono(String.class)
                    .timeout(Duration.ofSeconds(15))
                    .block();
            JsonNode result = objectMapper.readTree(response).path("chart").path("result").get(0);
            JsonNode timestamps = result.path("timestamp");
            JsonNode quotes = result.path("indicators").path("quote").get(0);
            List<StockPrice> prices = new ArrayList<>();
            for (int i = 0; i < timestamps.size(); i++) {
                JsonNode closeNode = quotes.path("close").get(i);
                if (closeNode == null || closeNode.isNull()) continue;
                long ts = timestamps.get(i).asLong();
                LocalDate date = Instant.ofEpochSecond(ts).atZone(ZoneId.of("Asia/Kolkata")).toLocalDate();
                prices.add(StockPrice.builder()
                        .stockId(stockId).date(date)
                        .open(toBD(quotes.path("open").get(i)))
                        .high(toBD(quotes.path("high").get(i)))
                        .low(toBD(quotes.path("low").get(i)))
                        .close(toBD(closeNode))
                        .volume(quotes.path("volume").get(i) != null ? quotes.path("volume").get(i).asLong(0) : 0)
                        .build());
            }
            return prices;
        } catch (Exception e) {
            throw new ExternalServiceException("Yahoo Finance", "History failed", e);
        }
    }

    @SuppressWarnings("unused")
    public List<StockPrice> getHistoricalPricesFallback(UUID stockId, String symbol, int days, Throwable t) {
        return List.of();
    }

    @Cacheable(value = "batchQuotes", key = "#symbols.toString()", unless = "#result.isEmpty()")
    public Map<String, Map<String, Object>> getBatchQuotes(List<String> symbols) {
        log.info("Batch quotes for {} stocks", symbols.size());
        Map<String, Map<String, Object>> result = new LinkedHashMap<>();
        for (String s : symbols) {
            try {
                result.put(s, getQuote(s));
            } catch (Exception e) {
                Map<String, Object> err = new HashMap<>();
                err.put("symbol", s);
                err.put("error", "unavailable");
                result.put(s, err);
            }
        }
        return result;
    }

    @Cacheable(value = "yahooSearch", key = "#query")
    public List<Map<String, Object>> searchYahoo(String query) {
        log.info("Yahoo search: {}", query);
        try {
            String response = yahooClient.get()
                    .uri("/v1/finance/search?q={q}&quotesCount=10&newsCount=0&region=IN&lang=en", query)
                    .retrieve()
                    .bodyToMono(String.class)
                    .timeout(Duration.ofSeconds(10))
                    .block();
            JsonNode quotes = objectMapper.readTree(response).path("quotes");
            List<Map<String, Object>> results = new ArrayList<>();
            for (JsonNode q : quotes) {
                String sym = q.path("symbol").asText("");
                if (sym.endsWith(".NS") || sym.endsWith(".BO")) {
                    Map<String, Object> stock = new LinkedHashMap<>();
                    stock.put("symbol", sym.replace(".NS", "").replace(".BO", ""));
                    stock.put("name", q.path("longname").asText(q.path("shortname").asText("")));
                    stock.put("exchange", sym.endsWith(".NS") ? "NSE" : "BSE");
                    stock.put("type", q.path("typeDisp").asText("Equity"));
                    results.add(stock);
                }
            }
            return results;
        } catch (Exception e) {
            log.error("Yahoo search failed: {}", e.getMessage());
            return List.of();
        }
    }

    @Cacheable(value = "indices", unless = "#result.isEmpty()")
    public Map<String, Map<String, Object>> getMarketIndices() {
        Map<String, Map<String, Object>> indices = new LinkedHashMap<>();

        Map<String, String> indexMap = Map.ofEntries(
                Map.entry("NIFTY 50", "^NSEI"),
                Map.entry("SENSEX", "^BSESN"),
                Map.entry("BANK NIFTY", "^NSEBANK")

//                Map.entry("NIFTY IT", "^CNXIT"),
//                Map.entry("NIFTY AUTO", "^CNXAUTO"),
//                Map.entry("NIFTY FMCG", "^CNXFMCG"),
//                Map.entry("NIFTY PHARMA", "^CNXPHARMA"),
//                Map.entry("NIFTY METAL", "^CNXMETAL"),
//                Map.entry("NIFTY ENERGY", "^CNXENERGY"),
//                Map.entry("NIFTY PSU BANK", "^CNXPSUBANK"),
//
//                Map.entry("NIFTY REALTY", "^CNXREALTY"),
//                Map.entry("NIFTY INFRA", "^CNXINFRA"),
//                Map.entry("NIFTY MEDIA", "^CNXMEDIA"),
//
//                Map.entry("NIFTY MIDCAP 50", "^NSEMDCP50"),
//                Map.entry("NIFTY MIDCAP 100", "^NSEMDCP100"),
//                Map.entry("NIFTY SMALLCAP 100", "^CNXSMLCAP"),
//
//                Map.entry("NIFTY NEXT 50", "^NSMIDCP"),
//                Map.entry("NIFTY 100", "^CNX100"),
//                Map.entry("NIFTY 200", "^CNX200"),
//                Map.entry("NIFTY 500", "^CNX500")
        );

        for (Map.Entry<String, String> entry : indexMap.entrySet()) {
            try {
                String response = yahooClient.get()
                        .uri("/v8/finance/chart/{s}?interval=1d&range=1d", entry.getValue())
                        .retrieve()
                        .bodyToMono(String.class)
                        .timeout(Duration.ofSeconds(8))
                        .block();
                JsonNode meta = objectMapper.readTree(response)
                        .path("chart").path("result").get(0).path("meta");
                double price = meta.path("regularMarketPrice").asDouble(0);
                double prev = meta.path("chartPreviousClose").asDouble(0);
                double change = price - prev;
                double pct = prev > 0 ? (change / prev) * 100 : 0;
                Map<String, Object> idx = new LinkedHashMap<>();
                idx.put("name", entry.getKey());
                idx.put("value", round(price));
                idx.put("change", round(change));
                idx.put("changePercent", round(pct));
                idx.put("isPositive", change >= 0);
                indices.put(entry.getKey(), idx);
            } catch (Exception e) {
                log.warn("Index fetch failed: {}", entry.getKey());
            }
        }
        return indices;
    }

    public Map<String, List<Map<String, Object>>> getTopMovers(List<String> symbols) {
        List<Map<String, Object>> all = new ArrayList<>();
        for (String s : symbols) {
            try {
                Map<String, Object> q = getQuote(s);
                if (!q.containsKey("error")) all.add(q);
            } catch (Exception ignored) {}
        }
        all.sort((a, b) -> Double.compare(
            ((Number) b.getOrDefault("changePercent", 0.0)).doubleValue(),
            ((Number) a.getOrDefault("changePercent", 0.0)).doubleValue()));

        List<Map<String, Object>> gainers = all.stream()
                .filter(q -> ((Number) q.getOrDefault("changePercent", 0.0)).doubleValue() > 0)
                .limit(5).collect(Collectors.toList());

        List<Map<String, Object>> losers = all.stream()
                .filter(q -> ((Number) q.getOrDefault("changePercent", 0.0)).doubleValue() < 0)
                .sorted((a, b) -> Double.compare(
                    ((Number) a.getOrDefault("changePercent", 0.0)).doubleValue(),
                    ((Number) b.getOrDefault("changePercent", 0.0)).doubleValue()))
                .limit(5).collect(Collectors.toList());

        Map<String, List<Map<String, Object>>> result = new LinkedHashMap<>();
        result.put("gainers", gainers);
        result.put("losers", losers);
        return result;
    }

    private BigDecimal toBD(JsonNode node) {
        if (node == null || node.isNull()) return null;
        return BigDecimal.valueOf(node.asDouble()).setScale(2, RoundingMode.HALF_UP);
    }

    private double round(double v) {
        return Math.round(v * 100.0) / 100.0;
    }
}
