package com.smartstock.modules.stock.domain.repository;

import com.smartstock.modules.stock.domain.model.StockFundamental;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface StockFundamentalRepository extends JpaRepository<StockFundamental, UUID> {
    Optional<StockFundamental> findByStockId(UUID stockId);
}
