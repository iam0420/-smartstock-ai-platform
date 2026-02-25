package com.smartstock.modules.stock.application.usecase;

import com.smartstock.common.dto.ApiResponse;
import com.smartstock.common.exception.ResourceNotFoundException;
import com.smartstock.modules.stock.application.dto.StockDetailDto;
import com.smartstock.modules.stock.application.dto.StockDto;
import com.smartstock.modules.stock.domain.model.Stock;
import com.smartstock.modules.stock.domain.model.StockFundamental;
import com.smartstock.modules.stock.domain.model.StockPrice;
import com.smartstock.modules.stock.domain.repository.StockFundamentalRepository;
import com.smartstock.modules.stock.domain.repository.StockPriceRepository;
import com.smartstock.modules.stock.domain.repository.StockRepository;
import com.smartstock.modules.stock.infrastructure.external.MarketDataService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class StockService {

    private static final Logger log = LoggerFactory.getLogger(StockService.class);

    private final StockRepository stockRepository;
    private final StockPriceRepository priceRepository;
    private final StockFundamentalRepository fundamentalRepository;
    private final MarketDataService marketDataService;

    public StockService(
            StockRepository stockRepository,
            StockPriceRepository priceRepository,
            StockFundamentalRepository fundamentalRepository,
            MarketDataService marketDataService
    ) {
        this.stockRepository = stockRepository;
        this.priceRepository = priceRepository;
        this.fundamentalRepository = fundamentalRepository;
        this.marketDataService = marketDataService;
    }

    @Cacheable(value = "stockSearch", key = "#query + '_' + #page + '_' + #size")
    @Transactional(readOnly = true)
    public Page<StockDto> searchStocks(String query, int page, int size) {
        Pageable pageable = PageRequest.of(page, Math.min(size, 50));
        Page<Stock> stocks = stockRepository.searchStocks(query.trim(), pageable);

        return stocks.map(this::toStockDto);
    }

    @Transactional(readOnly = true)
    public StockDetailDto getStockDetail(String symbol) {
        Stock stock = stockRepository.findBySymbolAndExchange(symbol.toUpperCase(), Stock.Exchange.NSE)
                .orElseThrow(() -> new ResourceNotFoundException("Stock", "symbol", symbol));

        Optional<StockFundamental> fundamentals = fundamentalRepository.findByStockId(stock.getId());
        List<StockPrice> priceHistory = priceRepository.findByStockIdAndDateRange(
                stock.getId(),
                LocalDate.now().minusMonths(6),
                LocalDate.now()
        );
        Optional<StockPrice> latestPrice = priceRepository.findTopByStockIdOrderByDateDesc(stock.getId());

        return buildStockDetail(stock, fundamentals.orElse(null), priceHistory, latestPrice.orElse(null));
    }

    @Transactional(readOnly = true)
    public List<StockDto> getStocksBySector(String sector) {
        return stockRepository.findBySector(sector).stream()
                .map(this::toStockDto)
                .collect(Collectors.toList());
    }

    @Transactional(readOnly = true)
    public List<String> getAllSectors() {
        return stockRepository.findAllSectors();
    }

    @Cacheable(value = "topStocks", key = "#category")
    @Transactional(readOnly = true)
    public List<StockDto> getTopStocks(String category) {
        return stockRepository.findByMarketCapCategory(category.toUpperCase()).stream()
                .map(this::toStockDto)
                .limit(20)
                .collect(Collectors.toList());
    }

    public Stock findStockById(UUID stockId) {
        return stockRepository.findById(stockId)
                .orElseThrow(() -> new ResourceNotFoundException("Stock", "id", stockId));
    }

    public Stock findStockBySymbol(String symbol) {
        return stockRepository.findBySymbolAndExchange(symbol.toUpperCase(), Stock.Exchange.NSE)
                .orElseThrow(() -> new ResourceNotFoundException("Stock", "symbol", symbol));
    }

    private StockDto toStockDto(Stock stock) {
        Optional<StockPrice> latestPrice = priceRepository.findTopByStockIdOrderByDateDesc(stock.getId());

        BigDecimal currentPrice = latestPrice.map(StockPrice::getClose).orElse(BigDecimal.ZERO);
        BigDecimal changePercent = BigDecimal.ZERO; // Will be calculated from real data

        return new StockDto(
                stock.getId(),
                stock.getSymbol(),
                stock.getExchange().name(),
                stock.getName(),
                stock.getSector(),
                stock.getIndustry(),
                stock.getMarketCapCategory(),
                currentPrice,
                changePercent,
                latestPrice.map(StockPrice::getHigh).orElse(null),
                latestPrice.map(StockPrice::getLow).orElse(null),
                latestPrice.map(StockPrice::getVolume).orElse(null)
        );
    }

    private StockDetailDto buildStockDetail(Stock stock, StockFundamental fundamentals,
                                             List<StockPrice> priceHistory, StockPrice latestPrice) {
        StockDetailDto.PriceInfo priceInfo = null;
        if (latestPrice != null) {
            priceInfo = new StockDetailDto.PriceInfo(
                    latestPrice.getClose(),
                    latestPrice.getOpen(),
                    latestPrice.getHigh(),
                    latestPrice.getLow(),
                    null, null, null,
                    latestPrice.getVolume(),
                    null, null
            );
        }

        StockDetailDto.FundamentalInfo fundInfo = null;
        if (fundamentals != null) {
            fundInfo = new StockDetailDto.FundamentalInfo(
                    fundamentals.getPeRatio(),
                    fundamentals.getPbRatio(),
                    fundamentals.getRoe(),
                    fundamentals.getRoce(),
                    fundamentals.getDebtToEquity(),
                    fundamentals.getDividendYield(),
                    fundamentals.getEps(),
                    fundamentals.getBookValue(),
                    fundamentals.getPromoterHolding(),
                    fundamentals.getRevenueGrowthYoy(),
                    fundamentals.getProfitGrowthYoy(),
                    fundamentals.getOperatingMargin(),
                    fundamentals.getNetMargin()
            );
        }

        List<StockDetailDto.PriceHistoryPoint> history = priceHistory.stream()
                .map(p -> new StockDetailDto.PriceHistoryPoint(
                        p.getDate().toString(),
                        p.getOpen(), p.getHigh(), p.getLow(), p.getClose(), p.getVolume()
                ))
                .collect(Collectors.toList());

        return new StockDetailDto(
                stock.getId(), stock.getSymbol(), stock.getExchange().name(),
                stock.getName(), stock.getSector(), stock.getIndustry(),
                stock.getMarketCapCategory(), priceInfo, fundInfo, history
        );
    }
}
