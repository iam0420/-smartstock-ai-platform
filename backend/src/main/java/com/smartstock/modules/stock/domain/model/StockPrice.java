package com.smartstock.modules.stock.domain.model;

import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "stock_prices")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class StockPrice {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "stock_id", nullable = false)
    private UUID stockId;

    @Column(nullable = false)
    private LocalDate date;

    @Column(precision = 12, scale = 2)
    private BigDecimal open;

    @Column(precision = 12, scale = 2)
    private BigDecimal high;

    @Column(precision = 12, scale = 2)
    private BigDecimal low;

    @Column(nullable = false, precision = 12, scale = 2)
    private BigDecimal close;

    @Column(name = "adj_close", precision = 12, scale = 2)
    private BigDecimal adjClose;

    @Column
    private Long volume;

    @Column(name = "created_at")
    @Builder.Default
    private Instant createdAt = Instant.now();
}
