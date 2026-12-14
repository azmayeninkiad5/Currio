import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/currency.dart';
import '../models/currency_pair.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/choice_pill.dart';
import '../widgets/common.dart';
import '../widgets/currency_badge.dart';
import '../widgets/currency_pill.dart';
import '../widgets/settings_card.dart';
import 'rate_trend_screen.dart';
import 'select_currency_screen.dart';

/// Tab 1: "Convert in seconds".
class ConvertScreen extends StatefulWidget {
  const ConvertScreen({super.key});

  @override
  State<ConvertScreen> createState() => _ConvertScreenState();
}

class _ConvertScreenState extends State<ConvertScreen> {
  static const _quickAmounts = [10.0, 50.0, 100.0, 500.0, 1000.0];

  final _amountController = TextEditingController();
  double _swapTurns = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs first time and every time AppState changes.
    _syncAmountField(AppScope.of(context));
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  double _parseAmount(String text) => double.tryParse(text) ?? 0;

  /// When the amount changes from outside the text field (a quick-amount
  /// chip, or a conversion loaded from History), show it in the field.
  void _syncAmountField(AppState state) {
    if (_parseAmount(_amountController.text) == state.amount) return;
    final text = state.amount.toStringAsFixed(2);
    _amountController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _pickCurrency({required bool isFrom}) async {
    final state = AppScope.read(context);
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => SelectCurrencyScreen(
          selected: isFrom ? state.fromCode : state.toCode,
        ),
      ),
    );
    if (code == null) return;
    if (isFrom) {
      state.setFrom(code);
    } else {
      state.setTo(code);
    }
  }

  void _swap() {
    setState(() => _swapTurns += 0.5);
    AppScope.read(context).swap();
  }

  void _setQuickAmount(double value) {
    FocusScope.of(context).unfocus();
    AppScope.read(context).setAmount(value);
  }

  void _convert() {
    FocusScope.of(context).unfocus();
    final state = AppScope.read(context);
    final summary = '${formatCompact(state.amount)} ${state.fromCode} → '
        '${formatNumber(state.convertedAmount, decimals: state.decimalPlaces)} '
        '${state.toCode}';
    final saved = state.recordConversion();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(saved ? '$summary · saved' : summary),
          action: saved
              ? SnackBarAction(label: 'View', onPressed: () => state.selectTab(1))
              : null,
        ),
      );
  }

  void _openTrend() {
    final state = AppScope.read(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RateTrendScreen(
          pair: CurrencyPair(state.fromCode, state.toCode),
          originTab: 0,
        ),
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Settings', style: AppText.h2),
              SizedBox(height: 14),
              SettingsCard(),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final from = state.currency(state.fromCode);
    final to = state.currency(state.toCode);
    final recent = state.history.take(2).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _Header(onSettings: _openSettings),
          const SizedBox(height: 22),
          const Text('Convert in seconds', style: AppText.h1),
          const SizedBox(height: 16),
          _buildAmountCards(state, from, to),
          const SizedBox(height: 12),
          Center(
            child: _RateLine(
              text: '1 ${from.code} = ${formatRate(state.currentRate)} ${to.code}',
              live: state.backendOnline && state.ratesSource == 'live',
              onTap: _openTrend,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < _quickAmounts.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: ChoicePill(
                    label: formatCompact(_quickAmounts[i]),
                    selected: state.amount == _quickAmounts[i],
                    height: 46,
                    horizontalPadding: 4,
                    onTap: () => _setQuickAmount(_quickAmounts[i]),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          _GradientButton(onPressed: _convert),
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(child: Text('Recent', style: AppText.sectionTitle)),
              TextButton(
                onPressed: () => state.selectTab(1),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  textStyle: AppText.link,
                ),
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Your conversions will show up here.',
                style: AppText.caption,
              ),
            ),
          for (final c in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                onTap: () => state.loadConversion(c),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${formatCompact(c.amount)} ${c.from}', style: AppText.title),
                          const SizedBox(height: 3),
                          Text(
                            '1 ${c.from} = ${formatRate(c.rate)} ${c.to}',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Text(
                        '${formatCompact(c.result)} ${c.to}',
                        style: AppText.title.copyWith(
                          fontSize: 16,
                          color: AppColors.accent,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The "You send" and "They get" cards with the swap button between them.
  Widget _buildAmountCards(AppState state, Currency from, Currency to) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Column(
          children: [
            _AmountCard(
              label: 'You send',
              goldTint: false,
              pill: CurrencyPill(
                currency: from,
                tone: BadgeTone.light,
                onTap: () => _pickCurrency(isFrom: true),
              ),
              amount: TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                // Digits only, one dot, at most 2 decimals and 9 whole digits.
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d{0,9}(\.\d{0,2})?')),
                ],
                style: AppText.amount,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: '0.00',
                  hintStyle: AppText.amount.copyWith(color: AppColors.textMuted),
                ),
                onChanged: (text) =>
                    AppScope.read(context).setAmount(_parseAmount(text)),
              ),
            ),
            const SizedBox(height: 12),
            _AmountCard(
              label: 'They get',
              goldTint: true,
              pill: CurrencyPill(
                currency: to,
                tone: BadgeTone.accent,
                onTap: () => _pickCurrency(isFrom: false),
              ),
              // FittedBox shrinks very large numbers instead of overflowing.
              amount: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatNumber(state.convertedAmount, decimals: state.decimalPlaces),
                  maxLines: 1,
                  style: AppText.amount.copyWith(color: AppColors.accent),
                ),
              ),
            ),
          ],
        ),
        _SwapButton(turns: _swapTurns, onPressed: _swap),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSettings});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    // The faint rings behind the header are drawn outside the row's bounds
    // (Clip.none) and ignore taps.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(
          top: -170,
          right: -150,
          child: IgnorePointer(
            child: CustomPaint(size: Size(280, 280), painter: _RingsPainter()),
          ),
        ),
        Row(
          children: [
            const CurrencyBadge(symbol: r'$', tone: BadgeTone.accent, size: 36),
            const SizedBox(width: 10),
            Text(
              'Currio',
              style: AppText.h2.copyWith(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            RoundIconButton(
              icon: Icons.tune_rounded,
              tooltip: 'Settings',
              onPressed: onSettings,
            ),
          ],
        ),
      ],
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.surfaceRaised.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, 95, paint);
    canvas.drawCircle(center, 135, paint);
  }

  @override
  bool shouldRepaint(_RingsPainter oldDelegate) => false;
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({
    required this.label,
    required this.amount,
    required this.pill,
    this.goldTint = false,
  });

  final String label;
  final Widget amount;
  final Widget pill;

  /// The "They get" card gets a warm gold tint so the result stands out.
  final bool goldTint;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 104,
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: goldTint
              ? [
                  AppColors.heroTop,
                  AppColors.cardBottom,
                  AppColors.accent.withValues(alpha: 0.10),
                ]
              : [AppColors.heroTop, AppColors.cardBottom],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: goldTint
              ? AppColors.accent.withValues(alpha: 0.35)
              : AppColors.border.withValues(alpha: 0.7),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppText.caption.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: amount),
              const SizedBox(width: 10),
              pill,
            ],
          ),
        ],
      ),
    );
  }
}

/// Gold-gradient Convert button with a soft glow shadow.
class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accentLight, AppColors.accent, AppColors.accentDeep],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: onPressed,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Convert',
                  style: AppText.button.copyWith(color: AppColors.onAccent),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 20, color: AppColors.onAccent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwapButton extends StatelessWidget {
  const _SwapButton({required this.turns, required this.onPressed});

  final double turns;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // The dark ring (page color) makes the button look cut into the cards,
    // centred exactly over the gap between the two amount cards.
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.background,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.glow.withValues(alpha: 0.35),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Tooltip(
        message: 'Swap currencies',
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.accentLight, AppColors.accentDeep],
            ),
            shape: BoxShape.circle,
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                width: 42,
                height: 42,
                child: AnimatedRotation(
                  turns: turns,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  child: const Icon(
                    Icons.swap_vert_rounded,
                    color: AppColors.onAccent,
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RateLine extends StatelessWidget {
  const _RateLine({required this.text, required this.live, required this.onTap});

  final String text;
  final bool live;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: live ? AppColors.live : AppColors.textMuted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: text,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(
                      text: live ? ' · Live rate' : ' · Saved rate',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
                style: AppText.body.copyWith(fontSize: 13.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
