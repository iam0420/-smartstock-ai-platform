package com.smartstock.modules.stock.application.dto;

import java.math.BigDecimal;
import java.util.UUID;

public record StockDto(
    UUID id,
    String symbol,
    String exchange,
    String name,
    String sector,
    String industry,
    String marketCapCategory,
    BigDecimal currentPrice,
    BigDecimal changePercent,
    BigDecimal dayHigh,
    BigDecimal dayLow,
    Long volume
) {}
