import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../bloc/analysis_bloc.dart';

class AnalysisPage extends StatelessWidget {
  final String symbol;
  const AnalysisPage({super.key, required this.symbol});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AnalysisBloc>()..add(RequestAnalysis(symbol)),
      child: _AnalysisContent(symbol: symbol),
    );
  }
}

class _AnalysisContent extends StatelessWidget {
  final String symbol;
  const _AnalysisContent({required this.symbol});

  Color _signalColor(String signal) {
    switch (signal) {
      case 'STRONG_BUY': return AppColors.strongBuy;
      case 'BUY': return AppColors.buy;
      case 'HOLD': return AppColors.hold;
      case 'SELL': return AppColors.sell;
      case 'STRONG_SELL': return AppColors.strongSell;
      default: return AppColors.hold;
    }
  }

  double _d(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text('AI Analysis - $symbol'),
      ),
      body: BlocBuilder<AnalysisBloc, AnalysisState>(
        builder: (context, state) {
          if (state is AnalysisLoading) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: AppColors.accent),
                  const SizedBox(height: 24),
                  Text('Analyzing $symbol...',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text('Gathering data, running technical analysis,\nand generating AI insights...',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall),
                ].animate(interval: 200.ms).fadeIn(),
              ),
            );
          }
          if (state is AnalysisError) {
            return Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.error_outline, size: 48, color: AppColors.textTertiary),
                const SizedBox(height: 16),
                Text(state.message),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () =>
                      context.read<AnalysisBloc>().add(RequestAnalysis(symbol)),
                  child: const Text('Retry Analysis'),
                ),
              ]),
            );
          }
          if (state is AnalysisLoaded) return _buildAnalysis(context, state.analysis);
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildAnalysis(BuildContext context, Map<String, dynamic> a) {
    final signal = a['signal'] ?? 'HOLD';
    final score = _d(a['overallScore']);
    final confidence = _d(a['confidence']);
    final color = _signalColor(signal);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Signal Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [color.withOpacity(0.8), color],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.3), blurRadius: 20,
                    offset: const Offset(0, 8)),
              ],
            ),
            child: Column(children: [
              Text('AI Signal', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 8),
              Text(signal.replaceAll('_', ' '),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1)),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _scoreChip('Score', '${score.toStringAsFixed(1)}/10'),
                const SizedBox(width: 16),
                _scoreChip('Confidence', '${(confidence * 100).toStringAsFixed(0)}%'),
                const SizedBox(width: 16),
                _scoreChip('Risk', a['riskLevel'] ?? 'MODERATE'),
              ]),
            ]),
          ).animate().fadeIn(duration: 500.ms).scale(begin: const Offset(0.95, 0.95)),

          const SizedBox(height: 24),

          // Score Breakdown
          Text('Score Breakdown',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (a['scores'] != null) ...[
            _scoreBar('Fundamental', _d(a['scores']['fundamental']), AppColors.chartBlue),
            _scoreBar('Technical', _d(a['scores']['technical']), AppColors.chartOrange),
            _scoreBar('Sentiment', _d(a['scores']['sentiment']), AppColors.accent),
          ],

          const SizedBox(height: 24),

          // Summary
          Text('Summary',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade100)),
            child: Text(a['summary'] ?? 'No summary available.',
                style: const TextStyle(fontSize: 14, height: 1.6)),
          ).animate().fadeIn(delay: 300.ms),

          const SizedBox(height: 24),

          // Key Factors
          if (a['keyFactors'] != null && (a['keyFactors'] as List).isNotEmpty) ...[
            Text('Key Factors',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...List<String>.from(a['keyFactors']).map((f) => _bulletItem(f, Icons.check_circle, AppColors.chartGreen)),
          ],

          if (a['risks'] != null && (a['risks'] as List).isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Risks',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...List<String>.from(a['risks']).map((r) => _bulletItem(r, Icons.warning_amber, AppColors.sell)),
          ],

          if (a['catalysts'] != null && (a['catalysts'] as List).isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Catalysts',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...List<String>.from(a['catalysts']).map((c) => _bulletItem(c, Icons.rocket_launch, AppColors.chartBlue)),
          ],

          const SizedBox(height: 24),

          // Disclaimer
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.hold.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.hold.withOpacity(0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.gavel, size: 16, color: AppColors.hold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(a['disclaimer'] ?? 'For educational purposes only.',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 600.ms),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _scoreChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(10)),
      child: Column(children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
      ]),
    );
  }

  Widget _scoreBar(String label, double score, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            Text('${score.toStringAsFixed(1)}/10',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score / 10,
              backgroundColor: color.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bulletItem(String text, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.4))),
      ]),
    );
  }
}
