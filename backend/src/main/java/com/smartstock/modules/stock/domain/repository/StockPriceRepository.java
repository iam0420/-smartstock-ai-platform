package com.smartstock.modules.stock.domain.repository;

import com.smartstock.modules.stock.domain.model.StockPrice;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface StockPriceRepository extends JpaRepository<StockPrice, Long> {

    @Query("SELECT sp FROM StockPrice sp WHERE sp.stockId = :stockId ORDER BY sp.date DESC")
    List<StockPrice> findLatestPrices(@Param("stockId") UUID stockId, Pageable pageable);

    Optional<StockPrice> findTopByStockIdOrderByDateDesc(UUID stockId);

    @Query("SELECT sp FROM StockPrice sp WHERE sp.stockId = :stockId AND sp.date BETWEEN :startDate AND :endDate ORDER BY sp.date ASC")
    List<StockPrice> findByStockIdAndDateRange(
            @Param("stockId") UUID stockId,
            @Param("startDate") LocalDate startDate,
            @Param("endDate") LocalDate endDate
    );

    long countByStockId(UUID stockId);
}
