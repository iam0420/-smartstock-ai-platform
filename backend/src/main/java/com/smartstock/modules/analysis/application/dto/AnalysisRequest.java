package com.smartstock.modules.analysis.application.dto;

import jakarta.validation.constraints.NotBlank;

public record AnalysisRequest(
    @NotBlank(message = "Stock symbol is required")
    String symbol,

    String analysisType // FULL, FUNDAMENTAL, TECHNICAL, QUICK
) {
    public String analysisType() {
        return analysisType != null ? analysisType : "FULL";
    }
}
