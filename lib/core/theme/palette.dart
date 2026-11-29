import 'package:flutter/material.dart';

/// The Mentis colour system. Widgets read colours through [Palette.of] so
/// light and dark modes stay perfectly consistent.
class Palette {
  const Palette({
    required this.bg,
    required this.bgAlt,
    required this.surface,
    required this.surfaceAlt,
    required this.primary,
    required this.primaryDeep,
    required this.primarySoft,
    required this.lavender,
    required this.lavenderSoft,
    required this.text,
    required this.textMuted,
    required this.border,
    required this.shadow,
    required this.danger,
    required this.success,
    required this.bubbleA,
    required this.bubbleB,
    required this.onPrimary,
  });

  final Color bg;
  final Color bgAlt;
  final Color surface;
  final Color surfaceAlt;
  final Color primary;
  final Color primaryDeep;
  final Color primarySoft;
  final Color lavender;
  final Color lavenderSoft;
  final Color text;
  final Color textMuted;
  final Color border;
  final Color shadow;
  final Color danger;
  final Color success;
  final Color bubbleA;
  final Color bubbleB;
  final Color onPrimary;

  static const Palette light = Palette(
    bg: Color(0xFFFFF8F3),
    bgAlt: Color(0xFFFBEEEA),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFFDF3EF),
    primary: Color(0xFFD99AA6),
    primaryDeep: Color(0xFFB06678),
    primarySoft: Color(0xFFF7DDE1),
    lavender: Color(0xFFA894C0),
    lavenderSoft: Color(0xFFECE4F3),
    text: Color(0xFF3B2F35),
    textMuted: Color(0xFF8A777E),
    border: Color(0xFFF0DCDD),
    shadow: Color(0x1F9C6674),
    danger: Color(0xFFC0566B),
    success: Color(0xFF6FA58A),
    bubbleA: Color(0xFFC98494),
    bubbleB: Color(0xFFA9576C),
    onPrimary: Color(0xFFFFFFFF),
  );

  static const Palette dark = Palette(
    bg: Color(0xFF1B1619),
    bgAlt: Color(0xFF231C20),
    surface: Color(0xFF2A2227),
    surfaceAlt: Color(0xFF30272D),
    primary: Color(0xFFE2A8B4),
    primaryDeep: Color(0xFFEBB9C3),
    primarySoft: Color(0xFF45313A),
    lavender: Color(0xFFBBA8D2),
    lavenderSoft: Color(0xFF3A3144),
    text: Color(0xFFF5EBEC),
    textMuted: Color(0xFFB7A3AA),
    border: Color(0xFF3D3238),
    shadow: Color(0x66000000),
    danger: Color(0xFFE58A9B),
    success: Color(0xFF8FC4A9),
    bubbleA: Color(0xFFE2A8B4),
    bubbleB: Color(0xFFD08A9B),
    onPrimary: Color(0xFF2B1A20),
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  LinearGradient get buttonGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [bubbleA, bubbleB],
      );

  LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [primarySoft, lavenderSoft],
      );
}
