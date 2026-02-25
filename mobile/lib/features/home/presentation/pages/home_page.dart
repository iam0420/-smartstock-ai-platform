import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection.dart';
import '../bloc/home_bloc.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<HomeBloc>()..add(LoadHomeData()),
      child: const _HomeContent(),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  double _d(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            context.read<HomeBloc>().add(RefreshHomeData());
            await Future.delayed(const Duration(seconds: 2));
          },
          color: AppColors.primary,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              // ===== HEADER =====
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SmartStock AI',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold, color: AppColors.primary)),
                          Text(_greeting(), style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      Row(children: [
                        IconButton(
                          onPressed: () => context.read<HomeBloc>().add(RefreshHomeData()),
                          icon: const Icon(Icons.refresh, color: AppColors.primary),
                        ),
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.primary.withOpacity(0.1),
                          child: Icon(Icons.person, color: AppColors.primary, size: 22),
                        ),
                      ]),
                    ],
                  ),
                ).animate().fadeIn(duration: 400.ms),
              ),

              // ===== SEARCH BAR =====
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: _SearchBar(onSearch: (q) {
                    context.read<HomeBloc>().add(SearchStocks(q));
                  }),
                ).animate().fadeIn(delay: 200.ms),
              ),

              // ===== CONTENT =====
              BlocBuilder<HomeBloc, HomeState>(
                builder: (context, state) {
                  if (state is HomeLoading) return SliverToBoxAdapter(child: _shimmer());
                  if (state is HomeError) return _errorView(context, state);
                  if (state is SearchResults) return _searchView(context, state);
                  if (state is HomeLoaded) return _liveHomeContent(context, state);
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                },
              ),

              // ===== DISCLAIMER =====
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.hold.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.hold.withOpacity(0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, size: 16, color: AppColors.hold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(AppConstants.financialDisclaimer,
                              style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ),
        ),
      ),
    );
  }

  // ===== LIVE HOME CONTENT =====
  SliverList _liveHomeContent(BuildContext context, HomeLoaded state) {
    return SliverList(
      delegate: SliverChildListDelegate([
        // ===== LIVE MARKET INDICES =====
        if (state.indices.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: _LiveMarketCard(indices: state.indices),
          ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.05),

        // ===== SECTORS =====
        if (state.sectors.isNotEmpty) ...[
          _sectionTitle(context, 'Sectors'),
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: state.sectors.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Chip(
                  label: Text(state.sectors[i], style: const TextStyle(fontSize: 12)),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: Colors.grey.shade200),
                ),
              ),
            ),
          ).animate().fadeIn(delay: 400.ms),
        ],

        // ===== TOP GAINERS - LIVE =====
        if (state.gainers.isNotEmpty) ...[
          _sectionTitle(context, '📈 Top Gainers (Live)'),
          ...state.gainers.asMap().entries.map((e) =>
            _liveStockTile(context, e.value)
                .animate().fadeIn(delay: Duration(milliseconds: 500 + e.key * 80))),
        ],

        // ===== TOP LOSERS - LIVE =====
        if (state.losers.isNotEmpty) ...[
          _sectionTitle(context, '📉 Top Losers (Live)'),
          ...state.losers.asMap().entries.map((e) =>
            _liveStockTile(context, e.value)
                .animate().fadeIn(delay: Duration(milliseconds: 600 + e.key * 80))),
        ],

        // ===== ALL NIFTY STOCKS =====
        _sectionTitle(context, '🏢 NIFTY 50 Stocks'),
        ...state.allStocks.asMap().entries.map((e) =>
          _stockTile(context, e.value)
              .animate().fadeIn(delay: Duration(milliseconds: 700 + e.key * 40))),
      ]),
    );
  }

  // ===== SEARCH RESULTS =====
  SliverList _searchView(BuildContext context, SearchResults state) {
    final allResults = [...state.dbResults, ...state.yahooResults];

    // Remove duplicates by symbol
    final seen = <String>{};
    final unique = allResults.where((r) {
      final sym = r['symbol']?.toString() ?? '';
      if (seen.contains(sym)) return false;
      seen.add(sym);
      return true;
    }).toList();

    if (unique.isEmpty) {
      return SliverList(
        delegate: SliverChildListDelegate([
          Padding(
            padding: const EdgeInsets.all(40),
            child: Column(children: [
              Icon(Icons.search_off, size: 64, color: AppColors.textTertiary),
              const SizedBox(height: 16),
              Text('No results for "${state.query}"',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              Text('Try searching with stock symbol like TCS, RELIANCE',
                  style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ]),
      );
    }

    return SliverList(
      delegate: SliverChildListDelegate([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text('${unique.length} results for "${state.query}"',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ),
        ...unique.asMap().entries.map((e) =>
          _stockTile(context, e.value)
              .animate().fadeIn(delay: Duration(milliseconds: 100 * e.key))),
      ]),
    );
  }

  SliverFillRemaining _errorView(BuildContext context, HomeError state) {
    return SliverFillRemaining(
      child: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.cloud_off, size: 64, color: AppColors.textTertiary),
          const SizedBox(height: 16),
          Text(state.message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => context.read<HomeBloc>().add(LoadHomeData()),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Retry'),
          ),
        ]),
      ),
    );
  }

  // ===== LIVE STOCK TILE (with real price & change) =====
  Widget _liveStockTile(BuildContext context, Map<String, dynamic> stock) {
    final symbol = stock['symbol']?.toString() ?? '';
    final price = _d(stock['price']);
    final change = _d(stock['changePercent']);
    final isPos = change >= 0;
    final volume = _d(stock['volume']);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        elevation: 1,
        shadowColor: Colors.black.withOpacity(0.05),
        child: InkWell(
          onTap: () => context.push('/stock/$symbol'),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Symbol Avatar
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isPos
                          ? [AppColors.chartGreen.withOpacity(0.1), AppColors.chartGreen.withOpacity(0.05)]
                          : [AppColors.chartRed.withOpacity(0.1), AppColors.chartRed.withOpacity(0.05)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(symbol.isNotEmpty ? symbol[0] : '?',
                        style: TextStyle(
                            color: isPos ? AppColors.chartGreen : AppColors.chartRed,
                            fontWeight: FontWeight.bold, fontSize: 20)),
                  ),
                ),
                const SizedBox(width: 12),

                // Symbol & Exchange
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(symbol, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 2),
                      Text(
                        'Vol: ${_formatVolume(volume)} • ${stock['exchange'] ?? 'NSE'}',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),

                // Price & Change
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('₹${price.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isPos ? AppColors.chartGreen : AppColors.chartRed).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(isPos ? Icons.arrow_upward : Icons.arrow_downward,
                            size: 12, color: isPos ? AppColors.chartGreen : AppColors.chartRed),
                        const SizedBox(width: 2),
                        Text('${isPos ? '+' : ''}${change.toStringAsFixed(2)}%',
                            style: TextStyle(
                                color: isPos ? AppColors.chartGreen : AppColors.chartRed,
                                fontWeight: FontWeight.w700, fontSize: 13)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== STOCK TILE (from DB - may not have live price) =====
  Widget _stockTile(BuildContext context, Map<String, dynamic> stock) {
    final symbol = stock['symbol']?.toString() ?? '';
    final name = stock['name']?.toString() ?? symbol;
    final price = _d(stock['currentPrice'] ?? stock['price']);
    final change = _d(stock['changePercent']);
    final isPos = change >= 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => context.push('/stock/$symbol'),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12)),
                  child: Center(
                    child: Text(symbol.isNotEmpty ? symbol[0] : '?',
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(symbol, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      Text(name, style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                if (price > 0) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('₹${price.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      if (change != 0)
                        Text('${isPos ? '+' : ''}${change.toStringAsFixed(2)}%',
                            style: TextStyle(
                                color: isPos ? AppColors.chartGreen : AppColors.chartRed,
                                fontWeight: FontWeight.w600, fontSize: 12)),
                    ],
                  ),
                ],
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, color: AppColors.textTertiary, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Text(text,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    );
  }

  Widget _shimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade100,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Container(height: 140, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
          const SizedBox(height: 16),
          ...List.generate(5, (_) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(height: 70, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14))),
          )),
        ]),
      ),
    );
  }

  String _formatVolume(double vol) {
    if (vol >= 10000000) return '${(vol / 10000000).toStringAsFixed(1)}Cr';
    if (vol >= 100000) return '${(vol / 100000).toStringAsFixed(1)}L';
    if (vol >= 1000) return '${(vol / 1000).toStringAsFixed(1)}K';
    return vol.toStringAsFixed(0);
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning ☀️';
    if (h < 17) return 'Good Afternoon 🌤️';
    return 'Good Evening 🌙';
  }
}

// ===== SEARCH BAR =====
class _SearchBar extends StatefulWidget {
  final Function(String) onSearch;
  const _SearchBar({required this.onSearch});
  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _ctrl = TextEditingController();
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: TextField(
        controller: _ctrl,
        onChanged: (q) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (_ctrl.text == q) widget.onSearch(q);
          });
        },
        decoration: InputDecoration(
          hintText: 'Search any stock... (TCS, Reliance, Adani)',
          hintStyle: TextStyle(color: AppColors.textTertiary, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: AppColors.textTertiary, size: 22),
          suffixIcon: _ctrl.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear, color: AppColors.textTertiary, size: 20),
                  onPressed: () { _ctrl.clear(); widget.onSearch(''); setState(() {}); })
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
        onTap: () => setState(() {}),
      ),
    );
  }
}

// ===== LIVE MARKET INDICES CARD =====
class _LiveMarketCard extends StatelessWidget {
  final Map<String, dynamic> indices;
  const _LiveMarketCard({required this.indices});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryLight],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Live Market', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.chartGreen, shape: BoxShape.circle)),
                  const SizedBox(width: 4),
                  const Text('LIVE', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: indices.entries.map((entry) {
              final data = Map<String, dynamic>.from(entry.value);
              final name = data['name']?.toString() ?? entry.key;
              final value = (data['value'] ?? 0).toString();
              final changePct = (data['changePercent'] ?? 0);
              final isPos = (data['isPositive'] ?? true) == true;
              final color = isPos ? AppColors.chartGreen : AppColors.chartRed;

              return Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(color: Colors.white60, fontSize: 10)),
                    const SizedBox(height: 4),
                    Text(_formatIndexValue(value),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 2),
                    Row(children: [
                      Icon(isPos ? Icons.arrow_upward : Icons.arrow_downward, size: 10, color: color),
                      Text('${isPos ? '+' : ''}${_formatChange(changePct)}%',
                          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
                    ]),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _formatIndexValue(String val) {
    try {
      double v = double.parse(val);
      if (v > 10000) return '${(v / 1000).toStringAsFixed(0)},${(v % 1000).toStringAsFixed(0).padLeft(3, '0')}';
      return v.toStringAsFixed(2);
    } catch (_) { return val; }
  }

  String _formatChange(dynamic val) {
    try { return double.parse(val.toString()).toStringAsFixed(2); }
    catch (_) { return '0.00'; }
  }
}
