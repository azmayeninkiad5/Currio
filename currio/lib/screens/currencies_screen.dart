import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../data/trend_data.dart';
import '../models/currency.dart';
import '../models/currency_pair.dart';
import '../models/trend_range.dart';
import '../state/app_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/common.dart';
import '../widgets/currency_badge.dart';
import 'rate_trend_screen.dart';

/// Tab 4: every currency's rate against the default currency.
///
/// This screen was not in the mockups. It reuses the same building blocks
/// (search field, cards, badges) so it looks like part of the same app.
class CurrenciesScreen extends StatefulWidget {
  const CurrenciesScreen({super.key});

  @override
  State<CurrenciesScreen> createState() => _CurrenciesScreenState();
}

class _CurrenciesScreenState extends State<CurrenciesScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final base = state.currency(state.defaultCurrency);
    final currencies = kCurrencies
        .where((c) => c.code != base.code && c.matches(_query))
        .toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text('Currencies', style: AppText.h1),
          const SizedBox(height: 4),
          Text(
            'Rates for 1 ${base.code} · ${state.backendOnline ? (state.ratesSource == 'live' ? 'Live rate' : 'Saved rate') : 'Sample rate'}',
            style: AppText.caption.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 16),
          SearchField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 16),
          if (currencies.isEmpty)
            Text(
              'No currency matches "$_query".',
              style: AppText.body.copyWith(color: AppColors.textSecondary),
            ),
          for (final currency in currencies)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _RateTile(base: base, currency: currency),
            ),
        ],
      ),
    );
  }
}

class _RateTile extends StatelessWidget {
  const _RateTile({required this.base, required this.currency});

  final Currency base;
  final Currency currency;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final pair = CurrencyPair(base.code, currency.code);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RateTrendScreen(pair: pair, originTab: 3),
        ),
      ),
      child: Row(
        children: [
          CurrencyBadge(symbol: currency.symbol, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(currency.code, style: AppText.title.copyWith(fontSize: 16)),
                const SizedBox(height: 2),
                Text(
                  currency.name,
                  style: AppText.caption,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  formatRate(state.rate(base.code, currency.code)),
                  style: AppText.title.copyWith(fontSize: 16),
                ),
              ),
              const SizedBox(height: 2),
              ChangeLabel(changeFor(pair, TrendRange.day), fontSize: 12),
            ],
          ),
        ],
      ),
    );
  }
}
