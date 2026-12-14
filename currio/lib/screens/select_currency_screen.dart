import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../models/currency.dart';
import '../state/app_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/choice_pill.dart';
import '../widgets/common.dart';
import '../widgets/currency_badge.dart';

/// Pushed screen that returns the picked currency code with
/// `Navigator.pop(context, code)`. The caller gets it from `await push(...)`.
class SelectCurrencyScreen extends StatefulWidget {
  const SelectCurrencyScreen({
    super.key,
    this.title = 'Select currency',
    this.selected,
    this.excluded = const {},
  });

  final String title;

  /// Code to show as selected (yellow, with a check mark).
  final String? selected;

  /// Codes to hide, e.g. the "from" currency when picking "to".
  final Set<String> excluded;

  @override
  State<SelectCurrencyScreen> createState() => _SelectCurrencyScreenState();
}

class _SelectCurrencyScreenState extends State<SelectCurrencyScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _pick(String code) {
    AppScope.read(context).rememberCurrency(code);
    Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final currencies = kCurrencies
        .where((c) => !widget.excluded.contains(c.code) && c.matches(_query))
        .toList();
    final recents = state.recentCodes
        .where((code) => !widget.excluded.contains(code))
        .toList();
    final showRecents = _query.isEmpty && recents.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(title: widget.title),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: SearchField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 24),
                children: [
                  if (showRecents) ...[
                    const _Indent(child: SectionLabel('Recent')),
                    _Indent(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final code in recents)
                            ChoicePill(
                              label: code,
                              selected: code == widget.selected,
                              height: 42,
                              radius: 999,
                              horizontalPadding: 18,
                              bordered: false,
                              unselectedColor: AppColors.surfaceRaised,
                              onTap: () => _pick(code),
                            ),
                        ],
                      ),
                    ),
                  ],
                  _Indent(
                    child: SectionLabel(
                      _query.isEmpty ? 'All currencies' : 'Results',
                    ),
                  ),
                  if (currencies.isEmpty)
                    _Indent(
                      child: Text(
                        'No currency matches "$_query".',
                        style: AppText.body.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  for (var i = 0; i < currencies.length; i++) ...[
                    _CurrencyRow(
                      currency: currencies[i],
                      selected: currencies[i].code == widget.selected,
                      onTap: () => _pick(currencies[i].code),
                    ),
                    if (i < currencies.length - 1)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        indent: 10,
                        endIndent: 10,
                        color: AppColors.divider,
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lines content up with the list rows (which have their own 10px inset).
class _Indent extends StatelessWidget {
  const _Indent({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: child,
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  const _CurrencyRow({
    required this.currency,
    required this.selected,
    required this.onTap,
  });

  final Currency currency;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.surface : Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: selected
              ? BorderSide(color: AppColors.accent.withValues(alpha: 0.55))
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(
              children: [
                CurrencyBadge(
                  symbol: currency.symbol,
                  tone: selected ? BadgeTone.accent : BadgeTone.muted,
                  size: 40,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currency.code,
                        style: AppText.title.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currency.name,
                        style: AppText.caption.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_rounded, color: AppColors.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
