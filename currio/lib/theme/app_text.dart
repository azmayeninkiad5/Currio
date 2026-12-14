import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The type scale. Every style sets the font family explicitly so it also
/// works inside widgets (buttons, snack bars) that replace the default style.
abstract final class AppText {
  static const String family = 'PlusJakartaSans';

  /// Plus Jakarta Sans has no Taka sign (৳), so it falls back to this font.
  static const List<String> fallback = ['TakaSymbol'];

  /// Big rate on the Rate trend screen ("121.50").
  static const display = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 48,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.8,
    height: 1.05,
    color: AppColors.textPrimary,
  );

  /// Amounts in the converter cards ("100.00").
  static const amount = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.0,
    height: 1.1,
    color: AppColors.textPrimary,
  );

  /// Screen titles ("Favorites", "Convert in seconds").
  static const h1 = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    height: 1.15,
    color: AppColors.textPrimary,
  );

  /// Titles of pushed screens and sheets ("Rate trend").
  static const h2 = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );

  /// Section headings inside a screen ("Recent").
  static const sectionTitle = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// First line of a card ("USD to BDT").
  static const title = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static const body = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  /// Second line of a card ("1 USD = 121.50 BDT").
  static const caption = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  /// Upper-case group labels ("TODAY", "SETTINGS").
  static const label = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.7,
    color: AppColors.textSecondary,
  );

  static const chip = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );

  static const nav = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  static const button = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 17,
    fontWeight: FontWeight.w700,
  );

  /// Yellow text actions ("See all", "Clear all").
  static const link = TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.accent,
  );
}
