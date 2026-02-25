package com.smartstock.modules.stock.application.dto;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

public record StockDetailDto(
    UUID id,
    String symbol,
    String exchange,
    String name,
    String sector,
    String industry,
    String marketCapCategory,
    PriceInfo price,
    FundamentalInfo fundamentals,
    List<PriceHistoryPoint> priceHistory
) {
    public record PriceInfo(
        BigDecimal current,
        BigDecimal open,
        BigDecimal high,
        BigDecimal low,
        BigDecimal previousClose,
        BigDecimal change,
        BigDecimal changePercent,
        Long volume,
        BigDecimal fiftyTwoWeekHigh,
        BigDecimal fiftyTwoWeekLow
    ) {}

    public record FundamentalInfo(
        BigDecimal peRatio,
        BigDecimal pbRatio,
        BigDecimal roe,
        BigDecimal roce,
        BigDecimal debtToEquity,
        BigDecimal dividendYield,
        BigDecimal eps,
        BigDecimal bookValue,
        BigDecimal promoterHolding,
        BigDecimal revenueGrowthYoy,
        BigDecimal profitGrowthYoy,
        BigDecimal operatingMargin,
        BigDecimal netMargin
    ) {}

    public record PriceHistoryPoint(
        String date,
        BigDecimal open,
        BigDecimal high,
        BigDecimal low,
        BigDecimal close,
        Long volume
    ) {}
}
