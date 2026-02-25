package com.smartstock.modules.analysis.domain.model;

import com.smartstock.common.util.BaseEntity;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

@Entity
@Table(name = "stock_analyses")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class StockAnalysis extends BaseEntity {

    @Column(name = "stock_id", nullable = false)
    private UUID stockId;

    @Column(name = "user_id")
    private UUID userId;

    @Enumerated(EnumType.STRING)
    @Column(name = "analysis_type", nullable = false, length = 50)
    private AnalysisType analysisType;

    @Column(name = "overall_score", precision = 3, scale = 1)
    private BigDecimal overallScore;

    @Enumerated(EnumType.STRING)
    @Column(length = 20)
    private Signal signal;

    @Column(precision = 3, scale = 2)
    private BigDecimal confidence;

    @Column(name = "fundamental_score", precision = 3, scale = 1)
    private BigDecimal fundamentalScore;

    @Column(name = "technical_score", precision = 3, scale = 1)
    private BigDecimal technicalScore;

    @Column(name = "sentiment_score", precision = 3, scale = 1)
    private BigDecimal sentimentScore;

    @Enumerated(EnumType.STRING)
    @Column(name = "risk_level", length = 20)
    private RiskLevel riskLevel;

    @Column(columnDefinition = "text")
    private String summary;

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(name = "detailed_analysis", nullable = false, columnDefinition = "jsonb")
    private Map<String, Object> detailedAnalysis;

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(name = "key_factors", columnDefinition = "jsonb")
    private Object keyFactors;

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(columnDefinition = "jsonb")
    private Object risks;

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(columnDefinition = "jsonb")
    private Object catalysts;

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(name = "price_targets", columnDefinition = "jsonb")
    private Map<String, Object> priceTargets;

    @Column(name = "ai_model", length = 50)
    private String aiModel;

    @Column(name = "tokens_used")
    private Integer tokensUsed;

    @Column(name = "processing_time_ms")
    private Long processingTimeMs;

    @Column(name = "expires_at")
    private Instant expiresAt;

    public enum AnalysisType {
        FULL, FUNDAMENTAL, TECHNICAL, QUICK
    }

    public enum Signal {
        STRONG_BUY, BUY, HOLD, SELL, STRONG_SELL
    }

    public enum RiskLevel {
        LOW, MODERATE, HIGH, VERY_HIGH
    }
}
