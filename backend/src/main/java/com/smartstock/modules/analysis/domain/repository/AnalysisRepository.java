package com.smartstock.modules.analysis.domain.repository;

import com.smartstock.modules.analysis.domain.model.StockAnalysis;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface AnalysisRepository extends JpaRepository<StockAnalysis, UUID> {

    @Query("SELECT sa FROM StockAnalysis sa WHERE sa.stockId = :stockId ORDER BY sa.createdAt DESC")
    Page<StockAnalysis> findByStockId(@Param("stockId") UUID stockId, Pageable pageable);

    @Query("SELECT sa FROM StockAnalysis sa WHERE sa.stockId = :stockId AND sa.expiresAt > :now ORDER BY sa.createdAt DESC")
    Optional<StockAnalysis> findLatestValidAnalysis(@Param("stockId") UUID stockId, @Param("now") Instant now);

    @Query("SELECT sa FROM StockAnalysis sa WHERE sa.userId = :userId ORDER BY sa.createdAt DESC")
    Page<StockAnalysis> findByUserId(@Param("userId") UUID userId, Pageable pageable);

    @Query("SELECT COUNT(sa) FROM StockAnalysis sa WHERE sa.userId = :userId AND sa.createdAt > :since")
    long countUserAnalysesSince(@Param("userId") UUID userId, @Param("since") Instant since);

    List<StockAnalysis> findTop10ByOrderByCreatedAtDesc();
}
