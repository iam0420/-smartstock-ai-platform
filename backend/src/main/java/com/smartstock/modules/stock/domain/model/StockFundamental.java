package com.smartstock.modules.stock.domain.model;

import com.smartstock.common.util.BaseEntity;
import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "stock_fundamentals")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class StockFundamental extends BaseEntity {

    @Column(name = "stock_id", nullable = false, unique = true)
    private UUID stockId;

    @Column(name = "pe_ratio", precision = 10, scale = 2)
    private BigDecimal peRatio;

    @Column(name = "pb_ratio", precision = 10, scale = 2)
    private BigDecimal pbRatio;

    @Column(precision = 10, scale = 2)
    private BigDecimal roe;

    @Column(precision = 10, scale = 2)
    private BigDecimal roce;

    @Column(name = "debt_to_equity", precision = 10, scale = 2)
    private BigDecimal debtToEquity;

    @Column(name = "current_ratio", precision = 10, scale = 2)
    private BigDecimal currentRatio;

    @Column(name = "dividend_yield", precision = 10, scale = 2)
    private BigDecimal dividendYield;

    @Column(precision = 12, scale = 2)
    private BigDecimal eps;

    @Column(name = "book_value", precision = 12, scale = 2)
    private BigDecimal bookValue;

    @Column(name = "face_value", precision = 10, scale = 2)
    private BigDecimal faceValue;

    @Column
    private Long revenue;

    @Column(name = "net_profit")
    private Long netProfit;

    @Column(name = "promoter_holding", precision = 5, scale = 2)
    private BigDecimal promoterHolding;

    @Column(name = "revenue_growth_yoy", precision = 10, scale = 2)
    private BigDecimal revenueGrowthYoy;

    @Column(name = "profit_growth_yoy", precision = 10, scale = 2)
    private BigDecimal profitGrowthYoy;

    @Column(name = "operating_margin", precision = 10, scale = 2)
    private BigDecimal operatingMargin;

    @Column(name = "net_margin", precision = 10, scale = 2)
    private BigDecimal netMargin;

    @Column(name = "free_cash_flow")
    private Long freeCashFlow;

    @Column(name = "data_source", length = 50)
    private String dataSource;

    @Column(name = "fetched_at")
    private Instant fetchedAt;
}
