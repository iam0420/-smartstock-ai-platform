import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../bloc/stock_detail_bloc.dart';
import '../widgets/stock_price_chart.dart';
import '../widgets/candlestick_chart.dart';
import '../widgets/chart_type_toggle.dart';

class StockDetailPage extends StatefulWidget {
  final String symbol;
  const StockDetailPage({super.key, required this.symbol});

  @override
  State<StockDetailPage> createState() => _StockDetailPageState();
}

class _StockDetailPageState extends State<StockDetailPage> {
  ChartType _chartType = ChartType.line;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<StockDetailBloc>()..add(LoadStockDetail(widget.symbol)),
      child: Scaffold(
        body: BlocBuilder<StockDetailBloc, StockDetailState>(
          builder: (context, state) {
            if (state is StockDetailLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is StockDetailError) {
              return Center(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: AppColors.textTertiary),
                  const SizedBox(height: 16), Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<StockDetailBloc>().add(LoadStockDetail(widget.symbol)),
                    child: const Text('Retry')),
                ],
              ));
            }
            if (state is StockDetailLoaded) return _body(context, state);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  double _d(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  String _vol(double v) {
    if (v >= 10000000) return '${(v / 10000000).toStringAsFixed(2)} Cr';
    if (v >= 100000) return '${(v / 100000).toStringAsFixed(2)} L';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)} K';
    return v.toStringAsFixed(0);
  }

  Widget _body(BuildContext context, StockDetailLoaded state) {
    final stock = state.stock;
    final quote = state.quote ?? {};
    final history = state.priceHistory;

    final price = _d(quote['price'] ?? stock['price']?['current']);
    final change = _d(quote['change']);
    final changePct = _d(quote['changePercent']);
    final isPos = changePct >= 0;
    final color = isPos ? AppColors.chartGreen : AppColors.chartRed;
    final open = _d(quote['open']);
    final high = _d(quote['dayHigh']);
    final low = _d(quote['dayLow']);
    final volume = _d(quote['volume']);
    final prevClose = _d(quote['previousClose']);
    final high52 = _d(quote['fiftyTwoWeekHigh']);
    final low52 = _d(quote['fiftyTwoWeekLow']);
    final marketState = quote['marketState']?.toString() ?? 'CLOSED';

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // App Bar
        SliverAppBar(
          pinned: true,
          leading: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_back_ios_new, size: 16)),
            onPressed: () => context.pop()),
          actions: [
            IconButton(icon: const Icon(Icons.bookmark_outline), onPressed: () {}),
            IconButton(icon: const Icon(Icons.share_outlined), onPressed: () {}),
          ],
          title: Text(widget.symbol),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ===== HEADER =====
                Row(children: [
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16)),
                    child: Center(child: Text(widget.symbol[0],
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 24))),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(stock['stock']?['name'] ?? stock['name'] ?? widget.symbol,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Row(children: [
                        _chip('NSE'), const SizedBox(width: 6),
                        _chip(marketState == 'REGULAR' ? '🟢 Open' : '🔴 Closed'),
                      ]),
                    ],
                  )),
                ]).animate().fadeIn(duration: 400.ms),

                const SizedBox(height: 20),

                // ===== PRICE =====
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('₹${price.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                    child: Row(children: [
                      Icon(isPos ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: color),
                      const SizedBox(width: 2),
                      Text('${isPos ? '+' : ''}${changePct.toStringAsFixed(2)}% (₹${change.toStringAsFixed(2)})',
                          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14)),
                    ]),
                  ),
                ]).animate().fadeIn(delay: 100.ms),

                const SizedBox(height: 24),

                // ===== CHART SECTION =====
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 4))],
                  ),
                  child: Column(
                    children: [
                      // Chart Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Price Chart',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          ChartTypeToggle(
                            selected: _chartType,
                            onChanged: (type) => setState(() => _chartType = type),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Chart
                      if (history.isNotEmpty) ...[
                        if (_chartType == ChartType.line)
                          StockPriceChart(
                            priceHistory: history,
                            currentPrice: price,
                            isPositive: isPos,
                          )
                        else
                          CandlestickChart(priceHistory: history),
                      ] else ...[
                        // Generate sample chart from available data
                        _buildSampleChart(price, isPos),
                      ],
                    ],
                  ),
                ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.05),

                const SizedBox(height: 20),

                // ===== DAY STATS =====
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Today's Stats",
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 16),

                      // Day Range Bar
                      _buildRangeBar('Day Range', low, high, price),
                      const SizedBox(height: 12),
                      _buildRangeBar('52W Range', low52, high52, price),

                      const SizedBox(height: 16),
                      const Divider(height: 1),
                      const SizedBox(height: 16),

                      // Stats Grid
                      Row(children: [
                        _stat('Open', '₹${open.toStringAsFixed(2)}'),
                        _stat('Prev Close', '₹${prevClose.toStringAsFixed(2)}'),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        _stat('Day High', '₹${high.toStringAsFixed(2)}'),
                        _stat('Day Low', '₹${low.toStringAsFixed(2)}'),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        _stat('Volume', _vol(volume)),
                        _stat('52W High', '₹${high52.toStringAsFixed(2)}'),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        _stat('52W Low', '₹${low52.toStringAsFixed(2)}'),
                        _stat('Exchange', 'NSE'),
                      ]),
                    ],
                  ),
                ).animate().fadeIn(delay: 300.ms),

                const SizedBox(height: 20),

                // ===== AI ANALYSIS BUTTON =====
                SizedBox(
                  width: double.infinity, height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/analysis/${widget.symbol}'),
                    icon: const Icon(Icons.auto_awesome, size: 22),
                    label: const Text('Get AI Analysis', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent, foregroundColor: Colors.white,
                      elevation: 4, shadowColor: AppColors.accent.withOpacity(0.3),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  ),
                ).animate().fadeIn(delay: 400.ms),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity, height: 56,
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.bookmark_add_outlined, size: 20),
                    label: const Text('Add to Watchlist', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: AppColors.primary.withOpacity(0.4), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  ),
                ).animate().fadeIn(delay: 500.ms),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Range bar (like Groww's day range indicator)
  Widget _buildRangeBar(String label, double min, double max, double current) {
    if (min == 0 || max == 0 || max <= min) return const SizedBox.shrink();

    final progress = ((current - min) / (max - min)).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          Text('₹${min.toStringAsFixed(0)} - ₹${max.toStringAsFixed(0)}',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ]),
        const SizedBox(height: 6),
        Stack(
          children: [
            Container(
              height: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                gradient: LinearGradient(colors: [
                  AppColors.chartRed.withOpacity(0.3),
                  AppColors.hold.withOpacity(0.3),
                  AppColors.chartGreen.withOpacity(0.3),
                ]),
              ),
            ),
            Positioned(
              left: progress * (MediaQuery.of(context).size.width - 80) - 6,
              child: Container(
                width: 12, height: 12,
                transform: Matrix4.translationValues(0, -3, 0),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 4)],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Sample chart when no history available
  Widget _buildSampleChart(double currentPrice, bool isPos) {
    // Generate synthetic data points around current price
    final random = List.generate(30, (i) {
      final variation = (i - 15) * currentPrice * 0.002;
      final noise = (i.isEven ? 1 : -1) * currentPrice * 0.005 * (i % 5);
      return {
        'date': DateTime.now().subtract(Duration(days: 30 - i)).toString().split(' ')[0],
        'close': currentPrice + variation + noise,
        'open': currentPrice + variation + noise - currentPrice * 0.003,
        'high': currentPrice + variation + noise + currentPrice * 0.008,
        'low': currentPrice + variation + noise - currentPrice * 0.008,
        'volume': 1000000 + (i * 100000),
      };
    });

    if (_chartType == ChartType.line) {
      return StockPriceChart(
        priceHistory: random,
        currentPrice: currentPrice,
        isPositive: isPos,
      );
    } else {
      return CandlestickChart(priceHistory: random);
    }
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w500)),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(color: AppColors.textTertiary, fontSize: 12)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
