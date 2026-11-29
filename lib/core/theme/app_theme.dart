import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'palette.dart';

class AppTheme {
  const AppTheme._();

  static final ThemeData light = _build(Palette.light, Brightness.light);
  static final ThemeData dark = _build(Palette.dark, Brightness.dark);

  static OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: width),
      );

  static ThemeData _build(Palette p, Brightness brightness) {
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    final scheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: brightness,
    ).copyWith(
      primary: p.primaryDeep,
      onPrimary: p.onPrimary,
      secondary: p.lavender,
      surface: p.surface,
      onSurface: p.text,
      error: p.danger,
      outline: p.border,
      outlineVariant: p.border,
    );

    TextStyle serif(double size) => GoogleFonts.cormorantGaramond(
          fontSize: size,
          fontWeight: FontWeight.w600,
          color: p.text,
          height: 1.1,
        );

    final body = GoogleFonts.dmSansTextTheme(base.textTheme)
        .apply(bodyColor: p.text, displayColor: p.text);
    final textTheme = body.copyWith(
      displaySmall: serif(40),
      headlineLarge: serif(34),
      headlineMedium: serif(30),
      headlineSmall: serif(26),
      titleLarge: serif(24),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: p.bg,
      iconTheme: IconThemeData(color: p.text),
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.primaryDeep,
        selectionColor: p.primary.withValues(alpha: 0.35),
        selectionHandleColor: p.primaryDeep,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: p.text,
        titleTextStyle: serif(26),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: TextStyle(color: p.textMuted),
        labelStyle: TextStyle(color: p.textMuted),
        border: _border(p.border),
        enabledBorder: _border(p.border),
        focusedBorder: _border(p.primary, 1.6),
        errorBorder: _border(p.danger),
        focusedErrorBorder: _border(p.danger, 1.6),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.primarySoft,
        side: BorderSide(color: p.border),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(color: p.text, fontWeight: FontWeight.w500),
        showCheckmark: false,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.text,
        contentTextStyle: TextStyle(color: p.bg),
        actionTextColor: p.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.border),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.primarySoft,
        elevation: 0,
        height: 68,
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
