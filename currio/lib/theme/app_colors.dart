import 'package:flutter/material.dart';

/// Every color in the app lives here — a premium dark-emerald identity
/// with a warm gold accent. Change a value once and the whole app follows.
///
/// Dark theme only: backgrounds stay deep emerald, text stays near-white
/// so contrast (and readability) never drops.
abstract final class AppColors {
  // Backgrounds, from darkest to lightest.
  static const background = Color(0xFF04211D); // deep midnight emerald
  static const surface = Color(0xFF0C3A33); // cards, bottom nav
  static const surfaceRaised = Color(0xFF135147); // pills, badges, chips
  static const chartBottom = Color(0xFF08322C); // bottom of the chart gradient

  // Hero / gradient stops (convert screen, chart card).
  static const heroTop = Color(0xFF0F4A3E);
  static const heroBottom = Color(0xFF072A25);
  static const cardTop = Color(0xFF0F453C);
  static const cardBottom = Color(0xFF0A332C);

  // Lines.
  static const border = Color(0xFF1C6A5D);
  static const borderStrong = Color(0xFF2A7D6E); // search field
  static const divider = Color(0xFF0C3831);

  // Brand — warm gold, with a light and a deep stop for gradients.
  static const accent = Color(0xFFFFC83D);
  static const accentLight = Color(0xFFFFD97A);
  static const accentDeep = Color(0xFFF5A623);
  static const onAccent = Color(0xFF062B27); // text and icons on yellow

  // Text — near-white on dark, always high contrast.
  static const textPrimary = Color(0xFFF1FBF7);
  static const textSecondary = Color(0xFFA8D4C8);
  static const textMuted = Color(0xFF86B1A7);

  // Status.
  static const positive = Color(0xFF76D89D);
  static const positiveBright = Color(0xFF86EFAC);
  static const negative = Color(0xFFF09A98);
  static const live = Color(0xFF4ADE80);

  // Soft gold glow used behind the swap button / hero.
  static const glow = Color(0xFFFFC83D);
}
