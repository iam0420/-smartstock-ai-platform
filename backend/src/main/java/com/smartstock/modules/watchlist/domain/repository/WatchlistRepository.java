package com.smartstock.modules.watchlist.domain.repository;

import com.smartstock.modules.watchlist.domain.model.Watchlist;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface WatchlistRepository extends JpaRepository<Watchlist, UUID> {
    List<Watchlist> findByUserIdOrderBySortOrder(UUID userId);
    Optional<Watchlist> findByUserIdAndIsDefaultTrue(UUID userId);
    long countByUserId(UUID userId);
}
