package com.smartstock.modules.analysis.application.usecase;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.smartstock.common.exception.BusinessException;
import com.smartstock.common.exception.ResourceNotFoundException;
import com.smartstock.config.ai.OpenAIClient;
import com.smartstock.modules.analysis.application.dto.AnalysisDto;
import com.smartstock.modules.analysis.application.dto.AnalysisRequest;
import com.smartstock.modules.analysis.domain.model.StockAnalysis;
import com.smartstock.modules.analysis.domain.repository.AnalysisRepository;
import com.smartstock.modules.analysis.domain.service.TechnicalAnalysisEngine;
import com.smartstock.modules.stock.application.usecase.StockService;
import com.smartstock.modules.stock.domain.model.Stock;
import com.smartstock.modules.stock.domain.model.StockFundamental;
import com.smartstock.modules.stock.domain.model.StockPrice;
import com.smartstock.modules.stock.domain.repository.StockFundamentalRepository;
import com.smartstock.modules.stock.domain.repository.StockPriceRepository;
import com.smartstock.modules.stock.infrastructure.external.MarketDataService;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.*;
import java.util.concurrent.CompletableFuture;

@Service
public class AIAnalysisService {

    private static final Logger log = LoggerFactory.getLogger(AIAnalysisService.class);

    private final AnalysisRepository analysisRepository;
    private final StockService stockService;
    private final StockPriceRepository priceRepository;
    private final StockFundamentalRepository fundamentalRepository;
    private final MarketDataService marketDataService;
    private final TechnicalAnalysisEngine technicalEngine;
    private final OpenAIClient openAIClient;
    private final ObjectMapper objectMapper;

    @Value("${ai-pipeline.analysis-timeout-seconds:60}")
    private int analysisTimeout;

    @Value("${ai-pipeline.cache.analysis-ttl-minutes:30}")
    private int analysisTtlMinutes;

    public AIAnalysisService(
            AnalysisRepository analysisRepository,
            StockService stockService,
            StockPriceRepository priceRepository,
            StockFundamentalRepository fundamentalRepository,
            MarketDataService marketDataService,
            TechnicalAnalysisEngine technicalEngine,
            OpenAIClient openAIClient,
            ObjectMapper objectMapper
    ) {
        this.analysisRepository = analysisRepository;
        this.stockService = stockService;
        this.priceRepository = priceRepository;
        this.fundamentalRepository = fundamentalRepository;
        this.marketDataService = marketDataService;
        this.technicalEngine = technicalEngine;
        this.openAIClient = openAIClient;
        this.objectMapper = objectMapper;
    }

    @Transactional
    @CircuitBreaker(name = "aiAnalysis", fallbackMethod = "analyzeStockFallback")
    public AnalysisDto analyzeStock(AnalysisRequest request, String userId) {
        long startTime = System.currentTimeMillis();
        String symbol = request.symbol().toUpperCase();
        log.info("Starting AI analysis for stock: {} requested by user: {}", symbol, userId);

        Stock stock = stockService.findStockBySymbol(symbol);
        Optional<StockAnalysis> cachedAnalysis = analysisRepository
                .findLatestValidAnalysis(stock.getId(), Instant.now());

        if (cachedAnalysis.isPresent()) {
            log.info("Returning cached analysis for {}", symbol);
            return toAnalysisDto(cachedAnalysis.get(), stock);
        }

        UUID userUUID = UUID.fromString(userId);
        long todayCount = analysisRepository.countUserAnalysesSince(
                userUUID, Instant.now().truncatedTo(ChronoUnit.DAYS));
        if (todayCount >= 20) {
            throw new BusinessException("Daily analysis limit reached.");
        }

        CompletableFuture<Map<String, Object>> quoteFuture = CompletableFuture
                .supplyAsync(() -> marketDataService.getQuote(symbol));

        CompletableFuture<List<StockPrice>> pricesFuture = CompletableFuture
                .supplyAsync(() -> {
                    List<StockPrice> prices = priceRepository.findByStockIdAndDateRange(
                            stock.getId(), LocalDate.now().minusMonths(6), LocalDate.now());
                    if (prices.isEmpty()) {
                        prices = marketDataService.getHistoricalPrices(stock.getId(), symbol, 180);
                    }
                    return prices;
                });

        CompletableFuture<Optional<StockFundamental>> fundamentalsFuture = CompletableFuture
                .supplyAsync(() -> fundamentalRepository.findByStockId(stock.getId()));

        CompletableFuture.allOf(quoteFuture, pricesFuture, fundamentalsFuture).join();

        Map<String, Object> quote = quoteFuture.join();
        List<StockPrice> prices = pricesFuture.join();
        Optional<StockFundamental> fundamentals = fundamentalsFuture.join();

        Map<String, Object> technicalAnalysis = technicalEngine.analyze(prices);
        String aiPrompt = buildAnalysisPrompt(stock, quote, technicalAnalysis, fundamentals.orElse(null));
        Map<String, Object> aiResult = callAI(aiPrompt);

        long processingTime = System.currentTimeMillis() - startTime;

        StockAnalysis analysis = StockAnalysis.builder()
                .stockId(stock.getId())
                .userId(userUUID)
                .analysisType(StockAnalysis.AnalysisType.valueOf(request.analysisType()))
                .overallScore(extractScore(aiResult, "overallScore"))
                .signal(extractSignal(aiResult))
                .confidence(extractScore(aiResult, "confidence"))
                .fundamentalScore(extractScore(aiResult, "fundamentalScore"))
                .technicalScore(new BigDecimal(technicalAnalysis.getOrDefault("score", 5.0).toString()))
                .sentimentScore(extractScore(aiResult, "sentimentScore"))
                .riskLevel(extractRiskLevel(aiResult))
                .summary(extractString(aiResult, "summary"))
                .detailedAnalysis(aiResult)
                .keyFactors(aiResult.get("keyFactors"))
                .risks(aiResult.get("risks"))
                .catalysts(aiResult.get("catalysts"))
                .priceTargets(extractPriceTargets(aiResult))
                .aiModel("gpt-4o-mini")
                .tokensUsed(extractInt(aiResult, "tokensUsed"))
                .processingTimeMs(processingTime)
                .expiresAt(Instant.now().plus(analysisTtlMinutes, ChronoUnit.MINUTES))
                .build();

        analysis = analysisRepository.save(analysis);
        log.info("Analysis completed for {} in {}ms", symbol, processingTime);
        return toAnalysisDto(analysis, stock);
    }

    @SuppressWarnings("unused")
    public AnalysisDto analyzeStockFallback(AnalysisRequest request, String userId, Throwable t) {
        log.error("AI Analysis failed for {}, returning fallback", request.symbol(), t);

        Stock stock = stockService.findStockBySymbol(request.symbol());
        List<StockPrice> prices = priceRepository.findByStockIdAndDateRange(
                stock.getId(), LocalDate.now().minusMonths(6), LocalDate.now());
        Map<String, Object> technicalAnalysis = technicalEngine.analyze(prices);

        StockAnalysis fallback = StockAnalysis.builder()
                .stockId(stock.getId())
                .userId(UUID.fromString(userId))
                .analysisType(StockAnalysis.AnalysisType.TECHNICAL)
                .overallScore(new BigDecimal(technicalAnalysis.getOrDefault("score", "5.0").toString()))
                .signal(StockAnalysis.Signal.valueOf(technicalAnalysis.getOrDefault("signal", "HOLD").toString()))
                .confidence(new BigDecimal("0.50"))
                .technicalScore(new BigDecimal(technicalAnalysis.getOrDefault("score", "5.0").toString()))
                .riskLevel(StockAnalysis.RiskLevel.MODERATE)
                .summary("AI analysis temporarily unavailable. Technical indicators suggest: " + technicalAnalysis.get("signal"))
                .detailedAnalysis(Map.of("technical", technicalAnalysis, "fallback", true))
                .processingTimeMs(0L)
                .expiresAt(Instant.now().plus(5, ChronoUnit.MINUTES))
                .build();

        fallback = analysisRepository.save(fallback);
        return toAnalysisDto(fallback, stock);
    }

    private String buildAnalysisPrompt(Stock stock, Map<String, Object> quote,
                                        Map<String, Object> technical, StockFundamental fundamentals) {
        StringBuilder prompt = new StringBuilder();
        prompt.append("You are a professional Indian stock market analyst.\n");
        prompt.append("IMPORTANT: Respond ONLY with valid JSON. No markdown.\n\n");

        prompt.append("=== STOCK INFO ===\n");
        prompt.append(String.format("Symbol: %s | Name: %s | Sector: %s | Industry: %s\n",
                stock.getSymbol(), stock.getName(), stock.getSector(), stock.getIndustry()));

        prompt.append("\n=== CURRENT PRICE DATA ===\n");
        prompt.append(String.format("Price: Rs%s | Change: %s%% | Volume: %s\n",
                quote.getOrDefault("price", "N/A"),
                quote.getOrDefault("changePercent", "N/A"),
                quote.getOrDefault("volume", "N/A")));

        prompt.append("\n=== TECHNICAL INDICATORS ===\n");
        prompt.append(String.format("RSI(14): %s | MACD: %s | SMA20: %s | SMA50: %s\n",
                technical.getOrDefault("rsi", "N/A"),
                technical.getOrDefault("macd", "N/A"),
                technical.getOrDefault("sma20", "N/A"),
                technical.getOrDefault("sma50", "N/A")));
        prompt.append(String.format("Technical Score: %s/10 | Trend: %s\n",
                technical.getOrDefault("score", "N/A"),
                technical.getOrDefault("trend", "N/A")));

        if (fundamentals != null) {
            prompt.append("\n=== FUNDAMENTAL DATA ===\n");
            prompt.append(String.format("P/E: %s | P/B: %s | ROE: %s%% | ROCE: %s%%\n",
                    fundamentals.getPeRatio(), fundamentals.getPbRatio(),
                    fundamentals.getRoe(), fundamentals.getRoce()));
            prompt.append(String.format("D/E: %s | Div Yield: %s%% | EPS: Rs%s\n",
                    fundamentals.getDebtToEquity(), fundamentals.getDividendYield(),
                    fundamentals.getEps()));
        }

        prompt.append("\n=== REQUIRED JSON OUTPUT ===\n");
        prompt.append("{\"overallScore\":<0-10>,\"signal\":\"<STRONG_BUY|BUY|HOLD|SELL|STRONG_SELL>\",");
        prompt.append("\"confidence\":<0-1>,\"fundamentalScore\":<0-10>,\"sentimentScore\":<0-10>,");
        prompt.append("\"riskLevel\":\"<LOW|MODERATE|HIGH|VERY_HIGH>\",\"summary\":\"<text>\",");
        prompt.append("\"keyFactors\":[\"...\"],\"risks\":[\"...\"],\"catalysts\":[\"...\"],");
        prompt.append("\"priceTargets\":{\"low\":<n>,\"mid\":<n>,\"high\":<n>}}");

        return prompt.toString();
    }

    private Map<String, Object> callAI(String prompt) {
        try {
            String systemPrompt = "You are a SEBI-aware Indian stock market analyst AI. " +
                "Always provide balanced analysis with proper risk warnings. " +
                "Respond ONLY with valid JSON.";

            String content = openAIClient.chat(systemPrompt, prompt);
            content = content.replaceAll("```json\\s*", "").replaceAll("```\\s*", "").trim();

            return objectMapper.readValue(content, new TypeReference<Map<String, Object>>() {});
        } catch (Exception e) {
            log.error("AI call failed", e);
            HashMap<String, Object> fallback = new HashMap<>();
            fallback.put("overallScore", 5.0);
            fallback.put("signal", "HOLD");
            fallback.put("confidence", 0.3);
            fallback.put("fundamentalScore", 5.0);
            fallback.put("sentimentScore", 5.0);
            fallback.put("riskLevel", "MODERATE");
            fallback.put("summary", "AI analysis could not be completed. Maintaining neutral outlook.");
            fallback.put("keyFactors", List.of("Limited data available"));
            fallback.put("risks", List.of("AI analysis incomplete"));
            fallback.put("catalysts", List.of("Further research needed"));
            fallback.put("priceTargets", Map.of("low", 0, "mid", 0, "high", 0));
            return fallback;
        }
    }

    public Page<AnalysisDto> getUserAnalyses(String userId, int page, int size) {
        Page<StockAnalysis> analyses = analysisRepository.findByUserId(
                UUID.fromString(userId), PageRequest.of(page, size));
        return analyses.map(a -> {
            Stock stock = stockService.findStockById(a.getStockId());
            return toAnalysisDto(a, stock);
        });
    }

    public AnalysisDto getAnalysisById(UUID analysisId) {
        StockAnalysis analysis = analysisRepository.findById(analysisId)
                .orElseThrow(() -> new ResourceNotFoundException("Analysis", "id", analysisId));
        Stock stock = stockService.findStockById(analysis.getStockId());
        return toAnalysisDto(analysis, stock);
    }

    @SuppressWarnings("unchecked")
    private AnalysisDto toAnalysisDto(StockAnalysis analysis, Stock stock) {
        List<String> keyFactors = analysis.getKeyFactors() instanceof List ?
                (List<String>) analysis.getKeyFactors() : List.of();
        List<String> risks = analysis.getRisks() instanceof List ?
                (List<String>) analysis.getRisks() : List.of();
        List<String> catalysts = analysis.getCatalysts() instanceof List ?
                (List<String>) analysis.getCatalysts() : List.of();

        AnalysisDto.PriceTargets targets = null;
        if (analysis.getPriceTargets() != null) {
            Map<String, Object> pt = analysis.getPriceTargets();
            targets = new AnalysisDto.PriceTargets(
                    toBigDecimal(pt.get("low")),
                    toBigDecimal(pt.get("mid")),
                    toBigDecimal(pt.get("high"))
            );
        }

        return new AnalysisDto(
                analysis.getId(),
                stock.getId(),
                stock.getSymbol(),
                stock.getName(),
                analysis.getAnalysisType().name(),
                analysis.getOverallScore(),
                analysis.getSignal() != null ? analysis.getSignal().name() : "HOLD",
                analysis.getConfidence(),
                new AnalysisDto.ScoreBreakdown(
                        analysis.getFundamentalScore(),
                        analysis.getTechnicalScore(),
                        analysis.getSentimentScore()
                ),
                analysis.getRiskLevel() != null ? analysis.getRiskLevel().name() : "MODERATE",
                analysis.getSummary(),
                keyFactors,
                risks,
                catalysts,
                targets,
                analysis.getAiModel(),
                analysis.getProcessingTimeMs(),
                analysis.getCreatedAt(),
                analysis.getExpiresAt(),
                AnalysisDto.DISCLAIMER
        );
    }

    private BigDecimal extractScore(Map<String, Object> result, String key) {
        Object val = result.get(key);
        if (val == null) return new BigDecimal("5.0");
        try { return new BigDecimal(val.toString()); }
        catch (Exception e) { return new BigDecimal("5.0"); }
    }

    private StockAnalysis.Signal extractSignal(Map<String, Object> result) {
        String signal = extractString(result, "signal");
        try { return StockAnalysis.Signal.valueOf(signal); }
        catch (Exception e) { return StockAnalysis.Signal.HOLD; }
    }

    private StockAnalysis.RiskLevel extractRiskLevel(Map<String, Object> result) {
        String risk = extractString(result, "riskLevel");
        try { return StockAnalysis.RiskLevel.valueOf(risk); }
        catch (Exception e) { return StockAnalysis.RiskLevel.MODERATE; }
    }

    private String extractString(Map<String, Object> result, String key) {
        Object val = result.get(key);
        return val != null ? val.toString() : "";
    }

    private int extractInt(Map<String, Object> result, String key) {
        Object val = result.get(key);
        if (val == null) return 0;
        try { return Integer.parseInt(val.toString()); }
        catch (Exception e) { return 0; }
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> extractPriceTargets(Map<String, Object> result) {
        Object targets = result.get("priceTargets");
        if (targets instanceof Map) return (Map<String, Object>) targets;
        return Map.of();
    }

    private BigDecimal toBigDecimal(Object val) {
        if (val == null) return BigDecimal.ZERO;
        try { return new BigDecimal(val.toString()); }
        catch (Exception e) { return BigDecimal.ZERO; }
    }
}
