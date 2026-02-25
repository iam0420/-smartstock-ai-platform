package com.smartstock.modules.stock.presentation.controller;

import com.smartstock.common.dto.ApiResponse;
import com.smartstock.modules.stock.application.dto.StockDetailDto;
import com.smartstock.modules.stock.application.dto.StockDto;
import com.smartstock.modules.stock.application.usecase.StockService;
import com.smartstock.modules.stock.domain.model.Stock;
import com.smartstock.modules.stock.domain.repository.StockRepository;
import com.smartstock.modules.stock.infrastructure.external.MarketDataService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.data.domain.Page;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.*;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/v1/stocks")
@Tag(name = "Stocks", description = "Stock data and market information")
public class StockController {

    private final StockService stockService;
    private final MarketDataService marketDataService;
    private final StockRepository stockRepository;

    public StockController(StockService stockService,
                          MarketDataService marketDataService,
                          StockRepository stockRepository) {
        this.stockService = stockService;
        this.marketDataService = marketDataService;
        this.stockRepository = stockRepository;
    }

    @GetMapping("/search")
    @Operation(summary = "Search stocks by name or symbol")
    public ResponseEntity<ApiResponse<Map<String, Object>>> searchStocks(
            @RequestParam String query,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        Page<StockDto> dbResults = stockService.searchStocks(query, page, size);
        List<Map<String, Object>> yahooResults = marketDataService.searchYahoo(query);
        Map<String, Object> response = new LinkedHashMap<>();
        response.put("content", dbResults.getContent());
        response.put("yahooResults", yahooResults);
        response.put("totalElements", dbResults.getTotalElements());
        response.put("totalPages", dbResults.getTotalPages());
        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @GetMapping("/{symbol}/quote")
    @Operation(summary = "Get real-time live quote")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getLiveQuote(@PathVariable String symbol) {
        Map<String, Object> quote = marketDataService.getQuote(symbol.toUpperCase());
        return ResponseEntity.ok(ApiResponse.success(quote));
    }

    @GetMapping("/{symbol}")
    @Operation(summary = "Get stock detail with live price")
    public ResponseEntity<ApiResponse<Map<String, Object>>> getStockDetail(@PathVariable String symbol) {
        String upper = symbol.toUpperCase();
        Map<String, Object> result = new LinkedHashMap<>();
        try {
            result.put("stock", stockService.getStockDetail(upper));
        } catch (Exception e) {
            result.put("stock", Map.of("symbol", upper));
        }
        try {
            result.put("liveQuote", marketDataService.getQuote(upper));
        } catch (Exception e) {
            result.put("liveQuote", Map.of("error", "Quote unavailable"));
        }
        return ResponseEntity.ok(ApiResponse.success(result));
    }

    @GetMapping("/market/indices")
    @Operation(summary = "Get live market indices")
    public ResponseEntity<ApiResponse<Map<String, Map<String, Object>>>> getMarketIndices() {
        return ResponseEntity.ok(ApiResponse.success(marketDataService.getMarketIndices()));
    }

    @GetMapping("/market/movers")
    @Operation(summary = "Get top gainers and losers")
    public ResponseEntity<ApiResponse<Map<String, List<Map<String, Object>>>>> getTopMovers() {
        List<String> symbols = stockRepository.findByMarketCapCategory("LARGE")
                .stream().map(Stock::getSymbol).limit(30).collect(Collectors.toList());
        return ResponseEntity.ok(ApiResponse.success(marketDataService.getTopMovers(symbols)));
    }

    @PostMapping("/quotes/batch")
    @Operation(summary = "Get live quotes for multiple stocks")
    public ResponseEntity<ApiResponse<Map<String, Map<String, Object>>>> getBatchQuotes(
            @RequestBody Map<String, List<String>> request) {
        List<String> symbols = request.getOrDefault("symbols", List.of());
        return ResponseEntity.ok(ApiResponse.success(marketDataService.getBatchQuotes(symbols)));
    }

    @GetMapping("/sectors")
    @Operation(summary = "Get all sectors")
    public ResponseEntity<ApiResponse<List<String>>> getSectors() {
        return ResponseEntity.ok(ApiResponse.success(stockService.getAllSectors()));
    }

    @GetMapping("/sector/{sector}")
    @Operation(summary = "Get stocks by sector")
    public ResponseEntity<ApiResponse<List<StockDto>>> getStocksBySector(@PathVariable String sector) {
        return ResponseEntity.ok(ApiResponse.success(stockService.getStocksBySector(sector)));
    }

    @GetMapping("/top/{category}")
    @Operation(summary = "Get top stocks by market cap")
    public ResponseEntity<ApiResponse<List<StockDto>>> getTopStocks(@PathVariable String category) {
        return ResponseEntity.ok(ApiResponse.success(stockService.getTopStocks(category)));
    }
}
