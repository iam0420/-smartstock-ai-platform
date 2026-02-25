package com.smartstock.modules.watchlist.presentation.controller;

import com.smartstock.common.dto.ApiResponse;
import com.smartstock.modules.watchlist.application.usecase.WatchlistService;
import com.smartstock.modules.watchlist.domain.model.Watchlist;
import com.smartstock.modules.watchlist.domain.model.WatchlistItem;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/v1/watchlists")
@Tag(name = "Watchlists", description = "Manage stock watchlists")
@SecurityRequirement(name = "bearerAuth")
public class WatchlistController {

    private final WatchlistService watchlistService;

    public WatchlistController(WatchlistService watchlistService) {
        this.watchlistService = watchlistService;
    }

    @PostMapping
    @Operation(summary = "Create a new watchlist")
    public ResponseEntity<ApiResponse<Watchlist>> createWatchlist(
            @RequestBody Map<String, String> request,
            Authentication auth
    ) {
        Watchlist watchlist = watchlistService.createWatchlist(
                auth.getName(), request.get("name"), request.get("description"));
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.success(watchlist, "Watchlist created"));
    }

    @GetMapping
    @Operation(summary = "Get user's watchlists")
    public ResponseEntity<ApiResponse<List<Watchlist>>> getWatchlists(Authentication auth) {
        List<Watchlist> watchlists = watchlistService.getUserWatchlists(auth.getName());
        return ResponseEntity.ok(ApiResponse.success(watchlists));
    }

    @PostMapping("/{watchlistId}/stocks")
    @Operation(summary = "Add stock to watchlist")
    public ResponseEntity<ApiResponse<WatchlistItem>> addStock(
            @PathVariable UUID watchlistId,
            @RequestBody Map<String, String> request,
            Authentication auth
    ) {
        WatchlistItem item = watchlistService.addStock(
                auth.getName(), watchlistId, request.get("symbol"));
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.success(item, "Stock added to watchlist"));
    }

    @DeleteMapping("/{watchlistId}/stocks/{symbol}")
    @Operation(summary = "Remove stock from watchlist")
    public ResponseEntity<ApiResponse<Void>> removeStock(
            @PathVariable UUID watchlistId,
            @PathVariable String symbol,
            Authentication auth
    ) {
        watchlistService.removeStock(auth.getName(), watchlistId, symbol);
        return ResponseEntity.ok(ApiResponse.success(null, "Stock removed from watchlist"));
    }
}
