package com.smartstock.modules.stock.domain.model;

import com.smartstock.common.util.BaseEntity;
import jakarta.persistence.*;
import lombok.*;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.util.Map;

@Entity
@Table(name = "stocks")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Stock extends BaseEntity {

    @Column(nullable = false, length = 20)
    private String symbol;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 10)
    private Exchange exchange;

    @Column(nullable = false)
    private String name;

    @Column(length = 100)
    private String sector;

    @Column(length = 100)
    private String industry;

    @Column(name = "market_cap")
    private Long marketCap;

    @Column(name = "market_cap_category", length = 20)
    private String marketCapCategory;

    @Column(length = 20)
    private String isin;

    @Column
    @Builder.Default
    private boolean listed = true;

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(columnDefinition = "jsonb")
    @Builder.Default
    private Map<String, Object> metadata = Map.of();

    public enum Exchange {
        NSE, BSE
    }

    public String getFullSymbol() {
        return symbol + "." + (exchange == Exchange.NSE ? "NS" : "BO");
    }
}
