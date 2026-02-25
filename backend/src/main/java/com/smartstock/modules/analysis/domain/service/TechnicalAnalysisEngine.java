package com.smartstock.modules.analysis.domain.service;

import com.smartstock.modules.stock.domain.model.StockPrice;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.MathContext;
import java.math.RoundingMode;
import java.util.*;

@Component
public class TechnicalAnalysisEngine {

    private static final Logger log = LoggerFactory.getLogger(TechnicalAnalysisEngine.class);
    private static final MathContext MC = new MathContext(10);

    public Map<String, Object> analyze(List<StockPrice> prices) {
        if (prices == null || prices.size() < 20) {
            return Map.of("error", "Insufficient price data for technical analysis",
                          "score", 5.0, "signal", "HOLD");
        }

        Map<String, Object> result = new LinkedHashMap<>();

        List<BigDecimal> closePrices = prices.stream()
                .map(StockPrice::getClose)
                .filter(Objects::nonNull)
                .toList();

        // Moving Averages
        BigDecimal sma20 = calculateSMA(closePrices, 20);
        BigDecimal sma50 = calculateSMA(closePrices, 50);
        BigDecimal sma200 = calculateSMA(closePrices, Math.min(200, closePrices.size()));
        BigDecimal ema12 = calculateEMA(closePrices, 12);
        BigDecimal ema26 = calculateEMA(closePrices, 26);

        result.put("sma20", sma20);
        result.put("sma50", sma50);
        result.put("sma200", sma200);
        result.put("ema12", ema12);
        result.put("ema26", ema26);

        // RSI
        double rsi = calculateRSI(closePrices, 14);
        result.put("rsi", round(rsi));

        // MACD
        Map<String, Double> macd = calculateMACD(closePrices);
        result.put("macd", macd);

        // Bollinger Bands
        Map<String, BigDecimal> bollingerBands = calculateBollingerBands(closePrices, 20);
        result.put("bollingerBands", bollingerBands);

        // Volume Analysis
        List<Long> volumes = prices.stream()
                .map(StockPrice::getVolume)
                .filter(Objects::nonNull)
                .toList();
        double avgVolume = volumes.stream().mapToLong(Long::longValue).average().orElse(0);
        long latestVolume = volumes.isEmpty() ? 0 : volumes.get(volumes.size() - 1);
        result.put("averageVolume", (long) avgVolume);
        result.put("latestVolume", latestVolume);
        result.put("volumeRatio", avgVolume > 0 ? round(latestVolume / avgVolume) : 0);

        // Generate Technical Score (0-10)
        double score = calculateTechnicalScore(closePrices, rsi, macd, sma20, sma50, sma200);
        result.put("score", round(score));

        // Signal
        String signal = deriveSignal(score);
        result.put("signal", signal);

        // Trend
        result.put("trend", determineTrend(closePrices, sma20, sma50));

        // Support & Resistance
        result.put("support", calculateSupport(prices));
        result.put("resistance", calculateResistance(prices));

        return result;
    }

    private BigDecimal calculateSMA(List<BigDecimal> prices, int period) {
        if (prices.size() < period) return BigDecimal.ZERO;
        BigDecimal sum = BigDecimal.ZERO;
        for (int i = prices.size() - period; i < prices.size(); i++) {
            sum = sum.add(prices.get(i));
        }
        return sum.divide(BigDecimal.valueOf(period), MC);
    }

    private BigDecimal calculateEMA(List<BigDecimal> prices, int period) {
        if (prices.size() < period) return calculateSMA(prices, prices.size());
        BigDecimal multiplier = BigDecimal.valueOf(2.0 / (period + 1));
        BigDecimal ema = calculateSMA(prices.subList(0, period), period);
        for (int i = period; i < prices.size(); i++) {
            ema = prices.get(i).subtract(ema).multiply(multiplier, MC).add(ema);
        }
        return ema;
    }

    private double calculateRSI(List<BigDecimal> prices, int period) {
        if (prices.size() < period + 1) return 50.0;

        double avgGain = 0, avgLoss = 0;
        for (int i = prices.size() - period; i < prices.size(); i++) {
            double change = prices.get(i).subtract(prices.get(i - 1)).doubleValue();
            if (change > 0) avgGain += change;
            else avgLoss += Math.abs(change);
        }
        avgGain /= period;
        avgLoss /= period;

        if (avgLoss == 0) return 100.0;
        double rs = avgGain / avgLoss;
        return 100.0 - (100.0 / (1.0 + rs));
    }

    private Map<String, Double> calculateMACD(List<BigDecimal> prices) {
        BigDecimal ema12 = calculateEMA(prices, 12);
        BigDecimal ema26 = calculateEMA(prices, 26);
        double macdLine = ema12.subtract(ema26).doubleValue();
        double signalLine = macdLine * 0.8; // Simplified
        double histogram = macdLine - signalLine;

        return Map.of(
                "macdLine", round(macdLine),
                "signalLine", round(signalLine),
                "histogram", round(histogram)
        );
    }

    private Map<String, BigDecimal> calculateBollingerBands(List<BigDecimal> prices, int period) {
        BigDecimal sma = calculateSMA(prices, period);
        BigDecimal variance = BigDecimal.ZERO;
        int start = Math.max(0, prices.size() - period);
        for (int i = start; i < prices.size(); i++) {
            BigDecimal diff = prices.get(i).subtract(sma);
            variance = variance.add(diff.multiply(diff, MC));
        }
        variance = variance.divide(BigDecimal.valueOf(period), MC);
        BigDecimal stdDev = BigDecimal.valueOf(Math.sqrt(variance.doubleValue()));
        BigDecimal two = BigDecimal.valueOf(2);

        return Map.of(
                "upper", sma.add(stdDev.multiply(two, MC)),
                "middle", sma,
                "lower", sma.subtract(stdDev.multiply(two, MC))
        );
    }

    private double calculateTechnicalScore(List<BigDecimal> closePrices, double rsi,
                                            Map<String, Double> macd, BigDecimal sma20,
                                            BigDecimal sma50, BigDecimal sma200) {
        double score = 5.0; // Neutral starting point
        BigDecimal currentPrice = closePrices.get(closePrices.size() - 1);

        // RSI Analysis (+/- 1.5 points)
        if (rsi < 30) score += 1.5;      // Oversold - bullish
        else if (rsi < 40) score += 0.75;
        else if (rsi > 70) score -= 1.5;  // Overbought - bearish
        else if (rsi > 60) score -= 0.75;

        // MACD Analysis (+/- 1 point)
        if (macd.get("histogram") > 0 && macd.get("macdLine") > macd.get("signalLine")) {
            score += 1.0;
        } else if (macd.get("histogram") < 0) {
            score -= 1.0;
        }

        // Moving Average Analysis (+/- 1.5 points)
        if (sma20 != null && currentPrice.compareTo(sma20) > 0) score += 0.5;
        else score -= 0.5;

        if (sma50 != null && currentPrice.compareTo(sma50) > 0) score += 0.5;
        else score -= 0.5;

        if (sma200 != null && currentPrice.compareTo(sma200) > 0) score += 0.5;
        else score -= 0.5;

        // Golden/Death Cross
        if (sma50 != null && sma200 != null) {
            if (sma50.compareTo(sma200) > 0) score += 0.5; // Golden cross
            else score -= 0.5; // Death cross
        }

        return Math.max(0, Math.min(10, score));
    }

    private String deriveSignal(double score) {
        if (score >= 8.0) return "STRONG_BUY";
        if (score >= 6.5) return "BUY";
        if (score >= 3.5) return "HOLD";
        if (score >= 2.0) return "SELL";
        return "STRONG_SELL";
    }

    private String determineTrend(List<BigDecimal> prices, BigDecimal sma20, BigDecimal sma50) {
        BigDecimal current = prices.get(prices.size() - 1);
        if (sma20 != null && sma50 != null) {
            if (current.compareTo(sma20) > 0 && sma20.compareTo(sma50) > 0) return "STRONG_UPTREND";
            if (current.compareTo(sma20) > 0) return "UPTREND";
            if (current.compareTo(sma20) < 0 && sma20.compareTo(sma50) < 0) return "STRONG_DOWNTREND";
            if (current.compareTo(sma20) < 0) return "DOWNTREND";
        }
        return "SIDEWAYS";
    }

    private BigDecimal calculateSupport(List<StockPrice> prices) {
        return prices.stream()
                .map(StockPrice::getLow)
                .filter(Objects::nonNull)
                .min(BigDecimal::compareTo)
                .orElse(BigDecimal.ZERO);
    }

    private BigDecimal calculateResistance(List<StockPrice> prices) {
        return prices.stream()
                .map(StockPrice::getHigh)
                .filter(Objects::nonNull)
                .max(BigDecimal::compareTo)
                .orElse(BigDecimal.ZERO);
    }

    private double round(double value) {
        return Math.round(value * 100.0) / 100.0;
    }
}
