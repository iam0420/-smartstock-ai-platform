import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/theme/app_theme.dart';

class StockPriceChart extends StatefulWidget {
  final List<Map<String, dynamic>> priceHistory;
  final double currentPrice;
  final bool isPositive;

  const StockPriceChart({
    super.key,
    required this.priceHistory,
    required this.currentPrice,
    required this.isPositive,
  });

  @override
  State<StockPriceChart> createState() => _StockPriceChartState();
}

class _StockPriceChartState extends State<StockPriceChart> {
  String _selectedPeriod = '1M';
  int? _touchedIndex;

  final List<String> _periods = ['1W', '1M', '3M', '6M', '1Y'];

  List<Map<String, dynamic>> get _filteredData {
    final now = DateTime.now();
    final days = switch (_selectedPeriod) {
      '1W' => 7,
      '1M' => 30,
      '3M' => 90,
      '6M' => 180,
      '1Y' => 365,
      _ => 30,
    };

    final cutoff = now.subtract(Duration(days: days));
    return widget.priceHistory.where((p) {
      try {
        final date = DateTime.parse(p['date'].toString());
        return date.isAfter(cutoff);
      } catch (_) {
        return true;
      }
    }).toList();
  }

  double _d(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final data = _filteredData;
    if (data.isEmpty) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Text('No chart data available',
            style: TextStyle(color: AppColors.textTertiary)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Period Selector
        _buildPeriodSelector(),
        const SizedBox(height: 16),

        // Price at touch point
        if (_touchedIndex != null && _touchedIndex! < data.length)
          _buildTouchedInfo(data[_touchedIndex!]),

        // Line Chart
        SizedBox(
          height: 250,
          child: _buildLineChart(data),
        ),

        const SizedBox(height: 16),

        // Volume Chart
        SizedBox(
          height: 60,
          child: _buildVolumeChart(data),
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: _periods.map((period) {
        final isSelected = _selectedPeriod == period;
        return GestureDetector(
          onTap: () => setState(() {
            _selectedPeriod = period;
            _touchedIndex = null;
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? AppColors.primary : Colors.grey.shade300,
              ),
            ),
            child: Text(
              period,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTouchedInfo(Map<String, dynamic> point) {
    final price = _d(point['close']);
    final date = point['date']?.toString() ?? '';
    final high = _d(point['high']);
    final low = _d(point['low']);
    final vol = _d(point['volume']);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(date, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          Text('₹${price.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          Text('H: ₹${high.toStringAsFixed(0)}',
              style: TextStyle(color: AppColors.chartGreen, fontSize: 11)),
          Text('L: ₹${low.toStringAsFixed(0)}',
              style: TextStyle(color: AppColors.chartRed, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildLineChart(List<Map<String, dynamic>> data) {
    final spots = <FlSpot>[];
    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    for (int i = 0; i < data.length; i++) {
      final close = _d(data[i]['close']);
      if (close > 0) {
        spots.add(FlSpot(i.toDouble(), close));
        if (close < minY) minY = close;
        if (close > maxY) maxY = close;
      }
    }

    if (spots.isEmpty) return const SizedBox.shrink();

    final padding = (maxY - minY) * 0.1;
    minY -= padding;
    maxY += padding;

    final color = widget.isPositive ? AppColors.chartGreen : AppColors.chartRed;

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: (maxY - minY) / 4,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Colors.grey.shade100,
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: (data.length / 5).ceilToDouble(),
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= data.length) return const SizedBox.shrink();
                final date = data[idx]['date']?.toString() ?? '';
                final parts = date.split('-');
                if (parts.length >= 3) {
                  return Text('${parts[2]}/${parts[1]}',
                      style: TextStyle(color: AppColors.textTertiary, fontSize: 9));
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 55,
              interval: (maxY - minY) / 4,
              getTitlesWidget: (value, meta) {
                return Text('₹${value.toStringAsFixed(0)}',
                    style: TextStyle(color: AppColors.textTertiary, fontSize: 9));
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: (spots.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        lineTouchData: LineTouchData(
          enabled: true,
          touchCallback: (event, response) {
            if (response?.lineBarSpots != null && response!.lineBarSpots!.isNotEmpty) {
              setState(() => _touchedIndex = response.lineBarSpots!.first.x.toInt());
            }
          },
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.primary,
            tooltipRoundedRadius: 8,
            getTooltipItems: (spots) {
              return spots.map((spot) {
                return LineTooltipItem(
                  '₹${spot.y.toStringAsFixed(2)}',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                );
              }).toList();
            },
          ),
          handleBuiltInTouches: true,
          getTouchedSpotIndicator: (barData, spotIndexes) {
            return spotIndexes.map((index) {
              return TouchedSpotIndicatorData(
                FlLine(color: color.withOpacity(0.5), strokeWidth: 1, dashArray: [4, 4]),
                FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) {
                    return FlDotCirclePainter(
                      radius: 6, color: Colors.white,
                      strokeWidth: 3, strokeColor: color,
                    );
                  },
                ),
              );
            }).toList();
          },
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.15,
            color: color,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withOpacity(0.3),
                  color.withOpacity(0.05),
                  color.withOpacity(0.0),
                ],
              ),
            ),
          ),
        ],
      ),
      duration: const Duration(milliseconds: 300),
    );
  }

  Widget _buildVolumeChart(List<Map<String, dynamic>> data) {
    final bars = <BarChartGroupData>[];
    double maxVol = 0;

    for (int i = 0; i < data.length; i++) {
      final vol = _d(data[i]['volume']);
      if (vol > maxVol) maxVol = vol;

      final close = _d(data[i]['close']);
      final open = _d(data[i]['open']);
      final isGreen = close >= open;

      bars.add(BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: vol,
            color: isGreen
                ? AppColors.chartGreen.withOpacity(0.4)
                : AppColors.chartRed.withOpacity(0.4),
            width: data.length > 60 ? 1.5 : data.length > 30 ? 2.5 : 4,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
          ),
        ],
      ));
    }

    if (bars.isEmpty) return const SizedBox.shrink();

    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: bars,
        maxY: maxVol * 1.1,
        barTouchData: BarTouchData(enabled: false),
      ),
    );
  }
}
