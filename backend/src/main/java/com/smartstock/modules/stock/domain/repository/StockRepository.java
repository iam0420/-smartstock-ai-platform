package com.smartstock.modules.stock.domain.repository;

import com.smartstock.modules.stock.domain.model.Stock;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface StockRepository extends JpaRepository<Stock, UUID> {
    Optional<Stock> findBySymbolAndExchange(String symbol, Stock.Exchange exchange);

    @Query("SELECT s FROM Stock s WHERE " +
           "LOWER(s.symbol) LIKE LOWER(CONCAT('%', :query, '%')) OR " +
           "LOWER(s.name) LIKE LOWER(CONCAT('%', :query, '%'))")
    Page<Stock> searchStocks(@Param("query") String query, Pageable pageable);

    List<Stock> findBySector(String sector);

    @Query("SELECT DISTINCT s.sector FROM Stock s WHERE s.sector IS NOT NULL ORDER BY s.sector")
    List<String> findAllSectors();

    List<Stock> findByMarketCapCategory(String category);
}
