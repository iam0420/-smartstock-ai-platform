import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class CandlestickChart extends StatelessWidget {
  final List<Map<String, dynamic>> priceHistory;

  const CandlestickChart({super.key, required this.priceHistory});

  double _d(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    if (priceHistory.isEmpty) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Text('No data', style: TextStyle(color: AppColors.textTertiary)),
      );
    }

    // Get last 30-60 candles
    final data = priceHistory.length > 60
        ? priceHistory.sublist(priceHistory.length - 60)
        : priceHistory;

    double minPrice = double.infinity;
    double maxPrice = double.negativeInfinity;

    for (final candle in data) {
      final high = _d(candle['high']);
      final low = _d(candle['low']);
      if (high > maxPrice) maxPrice = high;
      if (low < minPrice && low > 0) minPrice = low;
    }

    final padding = (maxPrice - minPrice) * 0.1;
    minPrice -= padding;
    maxPrice += padding;
    final range = maxPrice - minPrice;

    return Container(
      height: 250,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: CustomPaint(
        size: Size.infinite,
        painter: _CandlestickPainter(
          data: data,
          minPrice: minPrice,
          maxPrice: maxPrice,
          range: range,
        ),
      ),
    );
  }
}

class _CandlestickPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;
  final double minPrice;
  final double maxPrice;
  final double range;

  _CandlestickPainter({
    required this.data,
    required this.minPrice,
    required this.maxPrice,
    required this.range,
  });

  double _d(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty || range <= 0) return;

    final candleWidth = (size.width - 20) / data.length;
    final bodyWidth = candleWidth * 0.6;

    // Draw grid lines
    final gridPaint = Paint()
      ..color = Colors.grey.shade200
      ..strokeWidth = 0.5;

    for (int i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Draw candles
    for (int i = 0; i < data.length; i++) {
      final open = _d(data[i]['open']);
      final close = _d(data[i]['close']);
      final high = _d(data[i]['high']);
      final low = _d(data[i]['low']);

      if (open == 0 || close == 0) continue;

      final isGreen = close >= open;
      final color = isGreen ? AppColors.chartGreen : AppColors.chartRed;

      final x = 10 + i * candleWidth + candleWidth / 2;

      // Y position (inverted - top is high price)
      double priceToY(double price) {
        return size.height - ((price - minPrice) / range * size.height);
      }

      final openY = priceToY(open);
      final closeY = priceToY(close);
      final highY = priceToY(high);
      final lowY = priceToY(low);

      // Draw wick (high-low line)
      final wickPaint = Paint()
        ..color = color
        ..strokeWidth = 1;
      canvas.drawLine(Offset(x, highY), Offset(x, lowY), wickPaint);

      // Draw body (open-close rectangle)
      final bodyPaint = Paint()
        ..color = isGreen ? color : color
        ..style = isGreen ? PaintingStyle.stroke : PaintingStyle.fill
        ..strokeWidth = 1;

      final bodyTop = isGreen ? closeY : openY;
      final bodyBottom = isGreen ? openY : closeY;
      final bodyHeight = (bodyBottom - bodyTop).abs();

      canvas.drawRect(
        Rect.fromLTWH(
          x - bodyWidth / 2,
          bodyTop,
          bodyWidth,
          bodyHeight < 1 ? 1 : bodyHeight,
        ),
        bodyPaint,
      );

      // Fill green candles
      if (isGreen) {
        final fillPaint = Paint()
          ..color = color.withOpacity(0.3)
          ..style = PaintingStyle.fill;
        canvas.drawRect(
          Rect.fromLTWH(x - bodyWidth / 2, bodyTop, bodyWidth, bodyHeight < 1 ? 1 : bodyHeight),
          fillPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
