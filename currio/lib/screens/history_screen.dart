import 'package:flutter/material.dart';

import '../models/conversion.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/choice_pill.dart';
import '../widgets/common.dart';
import '../widgets/currency_badge.dart';

enum _Filter { all, saved, today }

/// Tab 2: past conversions grouped by day, with filters and stars.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _Filter _filter = _Filter.all;

  void _clearAll(AppState state) {
    final removed = state.clearHistory();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Cleared ${removed.length} conversions'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => state.restoreHistory(removed),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = DateTime.now();

    final items = state.history.where((c) {
      return switch (_filter) {
        _Filter.all => true,
        _Filter.saved => c.saved,
        _Filter.today => isSameDay(c.time, now),
      };
    }).toList();

    // Group by day. Map literals keep insertion order, and history is
    // newest first, so "Today" comes before "Yesterday".
    final groups = <String, List<Conversion>>{};
    for (final c in items) {
      groups.putIfAbsent(dayLabel(c.time, now), () => []).add(c);
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              const Expanded(child: Text('History', style: AppText.h1)),
              if (state.history.isNotEmpty)
                TextButton(
                  onPressed: () => _clearAll(state),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    textStyle: AppText.link,
                  ),
                  child: const Text('Clear all'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final filter in _Filter.values) ...[
                ChoicePill(
                  label: switch (filter) {
                    _Filter.all => 'All',
                    _Filter.saved => 'Saved',
                    _Filter.today => 'Today',
                  },
                  selected: filter == _filter,
                  radius: 999,
                  horizontalPadding: 22,
                  onTap: () => setState(() => _filter = filter),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
          if (items.isEmpty) _EmptyHistory(filter: _filter),
          for (final group in groups.entries) ...[
            SectionLabel(group.key),
            for (final c in group.value)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _HistoryTile(conversion: c),
              ),
          ],
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.conversion});

  final Conversion conversion;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final c = conversion;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      onTap: () => state.loadConversion(c),
      child: Row(
        children: [
          PairAvatar(
            fromSymbol: state.currency(c.from).symbol,
            toSymbol: state.currency(c.to).symbol,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formatCompact(c.amount)} ${c.from} → '
                  '${formatCompact(c.result)} ${c.to}',
                  style: AppText.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '1 ${c.from} = ${formatRate(c.rate)} · ${formatTime(c.time)}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: c.saved ? 'Remove from saved' : 'Save',
            onPressed: () => state.toggleSaved(c.id),
            icon: Icon(
              c.saved ? Icons.star_rounded : Icons.star_outline_rounded,
              color: c.saved ? AppColors.accent : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.filter});

  final _Filter filter;

  @override
  Widget build(BuildContext context) {
    final message = switch (filter) {
      _Filter.all => 'No conversions yet.\nConvert something and it shows up here.',
      _Filter.saved => 'Nothing saved yet.\nTap the star on a conversion to keep it.',
      _Filter.today => 'Nothing converted today.',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 64),
      child: Column(
        children: [
          const Icon(Icons.history_rounded, size: 48, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
