import 'package:flutter/material.dart';

import '../data/trend_data.dart';
import '../models/currency_pair.dart';
import '../models/trend_range.dart';
import '../state/app_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/common.dart';
import '../widgets/currency_badge.dart';
import '../widgets/settings_card.dart';
import 'rate_trend_screen.dart';
import 'select_currency_screen.dart';

/// Tab 3: starred currency pairs and the app settings.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  /// Two pushes in a row: pick "from", then pick "to".
  Future<void> _addPair(BuildContext context) async {
    // Grab what we need from `context` before the first `await`.
    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final from = await navigator.push<String>(
      MaterialPageRoute(
        builder: (_) => const SelectCurrencyScreen(title: 'Convert from'),
      ),
    );
    if (from == null) return;

    final to = await navigator.push<String>(
      MaterialPageRoute(
        builder: (_) => SelectCurrencyScreen(
          title: 'Convert to',
          excluded: {from},
        ),
      ),
    );
    if (to == null) return;

    final added = state.addFavorite(CurrencyPair(from, to));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            added ? '$from to $to added to Favorites' : '$from to $to is already a favorite',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text('Favorites', style: AppText.h1),
          const SizedBox(height: 18),
          if (state.favorites.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'No favorites yet. Add a pair you check often.',
                style: AppText.caption,
              ),
            ),
          for (final pair in state.favorites)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _FavoriteTile(pair: pair),
            ),
          DashedOutlineButton(
            label: '+ Add a currency pair',
            onTap: () => _addPair(context),
          ),
          const SectionLabel(
            'Settings',
            padding: EdgeInsets.only(top: 28, bottom: 10),
          ),
          const SettingsCard(),
        ],
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({required this.pair});

  final CurrencyPair pair;

  void _remove(BuildContext context) {
    final state = AppScope.read(context);
    final index = state.removeFavorite(pair);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${pair.from} to ${pair.to} removed'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => state.insertFavorite(index, pair),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final rate = state.rate(pair.from, pair.to);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RateTrendScreen(pair: pair, originTab: 2),
        ),
      ),
      child: Row(
        children: [
          PairAvatar(
            fromSymbol: state.currency(pair.from).symbol,
            toSymbol: state.currency(pair.to).symbol,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pair.from} to ${pair.to}',
                  style: AppText.title.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 3),
                Text(
                  '1 ${pair.from} = ${formatRate(rate)} ${pair.to}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          ChangeLabel(changeFor(pair, TrendRange.day)),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Remove from favorites',
            onPressed: () => _remove(context),
            icon: const Icon(Icons.star_rounded, color: AppColors.accent),
          ),
        ],
      ),
    );
  }
}
