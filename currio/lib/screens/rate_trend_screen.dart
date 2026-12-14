import 'package:flutter/material.dart';

import '../data/trend_data.dart';
import '../models/currency_pair.dart';
import '../models/rate_alert.dart';
import '../models/trend_range.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/format.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_card.dart';
import '../widgets/choice_pill.dart';
import '../widgets/common.dart';
import '../widgets/currency_badge.dart';
import '../widgets/trend_chart_painter.dart';

/// Pushed screen: chart, range buttons, stats and a rate alert for a pair.
class RateTrendScreen extends StatefulWidget {
  const RateTrendScreen({super.key, required this.pair, this.originTab = 0});

  final CurrencyPair pair;

  /// Which bottom tab opened this screen, so it stays highlighted.
  final int originTab;

  @override
  State<RateTrendScreen> createState() => _RateTrendScreenState();
}

class _RateTrendScreenState extends State<RateTrendScreen> {
  TrendRange _range = TrendRange.week;

  void _toggleAlert(AppState state, RateAlert alert, bool enabled) {
    final pair = widget.pair;
    state.setAlert(pair, alert.copyWith(enabled: enabled));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? 'Alert on: 1 ${pair.from} reaches ${formatRate(alert.target)} ${pair.to}'
                : 'Rate alert off',
          ),
        ),
      );
  }

  Future<void> _editAlert(AppState state, RateAlert alert) async {
    final target = await showDialog<double>(
      context: context,
      builder: (_) => _AlertTargetDialog(
        initialText: alert.target.toStringAsFixed(alert.target >= 1 ? 2 : 4),
        fromCode: widget.pair.from,
        toCode: widget.pair.to,
      ),
    );
    if (target == null) return;
    state.setAlert(widget.pair, RateAlert(target: target, enabled: true));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final pair = widget.pair;
    final from = state.currency(pair.from);
    final to = state.currency(pair.to);
    final rate = state.rate(pair.from, pair.to);

    final values = buildTrend(pair: pair, range: _range, currentRate: rate);
    final stats = TrendStats.of(values);
    final alert = state.alertFor(pair);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenHeader(title: 'Rate trend'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Row(
                    children: [
                      PairAvatar(
                        fromSymbol: from.symbol,
                        toSymbol: to.symbol,
                        backgroundColor: AppColors.background,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${from.code} to ${to.code}',
                        style: AppText.title.copyWith(fontSize: 17),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(formatRate(rate), style: AppText.display),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _ChangeChip(
                        percent: stats.changePercent,
                        period: _range.periodText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _TrendChart(
                    values: values,
                    labels: axisLabels(_range, DateTime.now()),
                    animationKey: _range,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (final range in TrendRange.values) ...[
                        if (range != TrendRange.values.first)
                          const SizedBox(width: 8),
                        Expanded(
                          child: ChoicePill(
                            label: range.label,
                            selected: range == _range,
                            height: 46,
                            radius: 14,
                            horizontalPadding: 4,
                            onTap: () => setState(() => _range = range),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _StatCard(label: 'High', value: stats.high)),
                      const SizedBox(width: 10),
                      Expanded(child: _StatCard(label: 'Low', value: stats.low)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(label: 'Average', value: stats.average),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    borderColor: AppColors.border,
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                    onTap: () => _editAlert(state, alert),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rate alert',
                                style: AppText.title.copyWith(fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Notify me when 1 ${from.code} reaches '
                                '${formatRate(alert.target)}',
                                style: AppText.caption.copyWith(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: alert.enabled,
                          onChanged: (on) => _toggleAlert(state, alert, on),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tap the alert to change the target. Chart ends at the current rate.',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Same bottom bar as the tabs. Tapping a tab closes this screen.
      bottomNavigationBar: AppBottomNav(
        currentIndex: widget.originTab,
        onTap: (index) {
          state.selectTab(index);
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }
}

class _ChangeChip extends StatelessWidget {
  const _ChangeChip({required this.percent, required this.period});

  final double percent;
  final String period;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '${formatPercent(percent)} $period',
        style: AppText.chip.copyWith(
          fontSize: 13,
          color: percent >= 0 ? AppColors.positiveBright : AppColors.negative,
        ),
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({
    required this.values,
    required this.labels,
    required this.animationKey,
  });

  final List<double> values;
  final List<String> labels;

  /// Changing this key restarts the draw-in animation.
  final Object animationKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 228,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.heroTop, AppColors.chartBottom],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(animationKey),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, progress, child) => CustomPaint(
                painter: TrendChartPainter(values: values, progress: progress),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final label in labels)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppText.caption.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRate(value),
              style: AppText.title.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog for the alert target. It owns its TextEditingController, so the
/// controller is disposed only after the dialog's closing animation ends.
class _AlertTargetDialog extends StatefulWidget {
  const _AlertTargetDialog({
    required this.initialText,
    required this.fromCode,
    required this.toCode,
  });

  final String initialText;
  final String fromCode;
  final String toCode;

  @override
  State<_AlertTargetDialog> createState() => _AlertTargetDialogState();
}

class _AlertTargetDialogState extends State<_AlertTargetDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialText);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = double.tryParse(_controller.text.trim());
    if (value == null || value <= 0) {
      setState(() => _error = 'Enter a number above 0');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final sideStyle = AppText.body.copyWith(color: AppColors.textSecondary);
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Text('Alert me at', style: AppText.h2),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: AppText.amount.copyWith(fontSize: 28),
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          prefixText: '1 ${widget.fromCode} = ',
          prefixStyle: sideStyle,
          suffixText: widget.toCode,
          suffixStyle: sideStyle,
          errorText: _error,
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.border),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.accent, width: 2),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.onAccent,
            textStyle: AppText.chip,
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
