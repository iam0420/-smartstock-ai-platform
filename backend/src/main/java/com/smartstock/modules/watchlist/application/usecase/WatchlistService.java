package com.smartstock.modules.watchlist.application.usecase;

import com.smartstock.common.exception.BusinessException;
import com.smartstock.common.exception.DuplicateResourceException;
import com.smartstock.common.exception.ResourceNotFoundException;
import com.smartstock.modules.stock.application.usecase.StockService;
import com.smartstock.modules.stock.domain.model.Stock;
import com.smartstock.modules.watchlist.domain.model.Watchlist;
import com.smartstock.modules.watchlist.domain.model.WatchlistItem;
import com.smartstock.modules.watchlist.domain.repository.WatchlistItemRepository;
import com.smartstock.modules.watchlist.domain.repository.WatchlistRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
public class WatchlistService {

    private static final Logger log = LoggerFactory.getLogger(WatchlistService.class);

    private final WatchlistRepository watchlistRepository;
    private final WatchlistItemRepository itemRepository;
    private final StockService stockService;

    public WatchlistService(WatchlistRepository watchlistRepository,
                          WatchlistItemRepository itemRepository,
                          StockService stockService) {
        this.watchlistRepository = watchlistRepository;
        this.itemRepository = itemRepository;
        this.stockService = stockService;
    }

    @Transactional
    public Watchlist createWatchlist(String userId, String name, String description) {
        UUID userUUID = UUID.fromString(userId);

        if (watchlistRepository.countByUserId(userUUID) >= 10) {
            throw new BusinessException("Maximum 10 watchlists allowed");
        }

        boolean isFirst = watchlistRepository.findByUserIdOrderBySortOrder(userUUID).isEmpty();

        Watchlist watchlist = Watchlist.builder()
                .userId(userUUID)
                .name(name)
                .description(description)
                .isDefault(isFirst)
                .build();

        return watchlistRepository.save(watchlist);
    }

    @Transactional(readOnly = true)
    public List<Watchlist> getUserWatchlists(String userId) {
        return watchlistRepository.findByUserIdOrderBySortOrder(UUID.fromString(userId));
    }

    @Transactional
    public WatchlistItem addStock(String userId, UUID watchlistId, String symbol) {
        Watchlist watchlist = getWatchlistForUser(userId, watchlistId);
        Stock stock = stockService.findStockBySymbol(symbol);

        if (itemRepository.existsByWatchlistIdAndStockId(watchlistId, stock.getId())) {
            throw new DuplicateResourceException("Stock already in watchlist");
        }

        WatchlistItem item = WatchlistItem.builder()
                .watchlistId(watchlistId)
                .stockId(stock.getId())
                .build();

        return itemRepository.save(item);
    }

    @Transactional
    public void removeStock(String userId, UUID watchlistId, String symbol) {
        getWatchlistForUser(userId, watchlistId);
        Stock stock = stockService.findStockBySymbol(symbol);
        itemRepository.deleteByWatchlistIdAndStockId(watchlistId, stock.getId());
    }

    private Watchlist getWatchlistForUser(String userId, UUID watchlistId) {
        Watchlist watchlist = watchlistRepository.findById(watchlistId)
                .orElseThrow(() -> new ResourceNotFoundException("Watchlist", "id", watchlistId));
        if (!watchlist.getUserId().toString().equals(userId)) {
            throw new BusinessException("Access denied to this watchlist");
        }
        return watchlist;
    }
}
