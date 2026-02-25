package com.smartstock.modules.watchlist.domain.repository;

import com.smartstock.modules.watchlist.domain.model.WatchlistItem;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface WatchlistItemRepository extends JpaRepository<WatchlistItem, UUID> {
    List<WatchlistItem> findByWatchlistIdOrderBySortOrder(UUID watchlistId);
    Optional<WatchlistItem> findByWatchlistIdAndStockId(UUID watchlistId, UUID stockId);
    boolean existsByWatchlistIdAndStockId(UUID watchlistId, UUID stockId);
    void deleteByWatchlistIdAndStockId(UUID watchlistId, UUID stockId);
}
