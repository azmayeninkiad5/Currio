import 'package:flutter/material.dart';

import '../screens/select_currency_screen.dart';
import '../state/app_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/format.dart';
import 'app_card.dart';

/// The settings group from the Favorites screen. Also reused in the
/// bottom sheet that opens from the settings button on Convert.
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          _ValueRow(
            title: 'Default currency',
            subtitle: 'Used when you open the app',
            value: state.defaultCurrency,
            onTap: () => _pickDefaultCurrency(context),
          ),
          _ValueRow(
            title: 'Decimal places',
            subtitle: 'For converted amounts',
            value: '${state.decimalPlaces}',
            onTap: () => _pickDecimalPlaces(context),
          ),
          _SwitchRow(
            title: 'Auto-refresh rates',
            subtitle: 'Update when you open the app',
            value: state.autoRefresh,
            onChanged: state.setAutoRefresh,
          ),
          _SwitchRow(
            title: 'Save conversions',
            subtitle: 'Keep recent ones in History',
            value: state.saveConversions,
            onChanged: state.setSaveConversions,
          ),
        ],
      ),
    );
  }

  Future<void> _pickDefaultCurrency(BuildContext context) async {
    final state = AppScope.read(context);
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => SelectCurrencyScreen(
          title: 'Default currency',
          selected: state.defaultCurrency,
        ),
      ),
    );
    if (code != null) state.setDefaultCurrency(code);
  }

  Future<void> _pickDecimalPlaces(BuildContext context) async {
    final state = AppScope.read(context);
    final places = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Decimal places', style: AppText.h2),
            ),
            for (final option in const [0, 1, 2, 3, 4])
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text('$option', style: AppText.title),
                subtitle: Text(
                  'e.g. ${formatNumber(12150.5, decimals: option)}',
                  style: AppText.caption,
                ),
                trailing: option == state.decimalPlaces
                    ? const Icon(Icons.check_rounded, color: AppColors.accent)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(option),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (places != null) state.setDecimalPlaces(places);
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Expanded(child: _RowText(title: title, subtitle: subtitle)),
            Text(value, style: AppText.link.copyWith(fontSize: 15)),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    // MergeSemantics makes screen readers announce the row and the switch
    // as one control. Tapping anywhere on the row flips the switch.
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 10, 6),
          child: Row(
            children: [
              Expanded(child: _RowText(title: title, subtitle: subtitle)),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

class _RowText extends StatelessWidget {
  const _RowText({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.title),
        const SizedBox(height: 2),
        Text(subtitle, style: AppText.caption),
      ],
    );
  }
}
