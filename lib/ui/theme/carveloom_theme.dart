import 'package:material_ui/material_ui.dart';

class BrandColors {
  const BrandColors._();

  static const Color background = Color(0xFF090E14);
  static const Color surface = Color(0xFF101720);
  static const Color card = Color(0xFF141E28);
  static const Color cardHigh = Color(0xFF1A2632);
  static const Color border = Color(0xFF263543);
  static const Color orange = Color(0xFFFF8A2A);
  static const Color orangeBright = Color(0xFFFFB25C);
  static const Color cyan = Color(0xFF43C6D4);
  static const Color text = Color(0xFFEAF1F7);
  static const Color muted = Color(0xFF93A4B4);
  static const Color good = Color(0xFF58D68D);
  static const Color danger = Color(0xFFFF5E63);
}

class CarveLoomTheme {
  const CarveLoomTheme._();

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: BrandColors.orange,
      brightness: Brightness.dark,
    ).copyWith(
      primary: BrandColors.orange,
      onPrimary: Colors.black,
      primaryContainer: const Color(0xFF3B2310),
      onPrimaryContainer: BrandColors.orangeBright,
      secondary: BrandColors.cyan,
      onSecondary: Colors.black,
      secondaryContainer: const Color(0xFF0E2F35),
      onSecondaryContainer: const Color(0xFFB6F3F9),
      surface: BrandColors.surface,
      onSurface: BrandColors.text,
      onSurfaceVariant: BrandColors.muted,
      outline: BrandColors.border,
      outlineVariant: const Color(0xFF1C2A37),
      error: BrandColors.danger,
      onError: Colors.black,
      surfaceContainerLowest: BrandColors.background,
      surfaceContainerLow: BrandColors.surface,
      surfaceContainer: BrandColors.surface,
      surfaceContainerHigh: BrandColors.card,
      surfaceContainerHighest: BrandColors.cardHigh,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: 'NotoSans',
      scaffoldBackgroundColor: BrandColors.background,
      visualDensity: VisualDensity.standard,
    );
    final textTheme = base.textTheme
        .apply(
          bodyColor: BrandColors.text,
          displayColor: BrandColors.text,
          fontFamily: 'NotoSans',
          fontFamilyFallback: const [
            'NotoSansSC',
            'NotoSansDevanagari',
            'NotoSans',
          ],
        )
        .copyWith(
          titleLarge: const TextStyle(
            fontFamily: 'NotoSans',
            fontFamilyFallback: ['NotoSansSC', 'NotoSansDevanagari'],
            fontWeight: FontWeight.w700,
            fontSize: 22,
            letterSpacing: -0.3,
          ),
          titleMedium: const TextStyle(
            fontFamily: 'NotoSans',
            fontFamilyFallback: ['NotoSansSC', 'NotoSansDevanagari'],
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
          labelLarge: const TextStyle(
            fontFamily: 'NotoSans',
            fontFamilyFallback: ['NotoSansSC', 'NotoSansDevanagari'],
            fontWeight: FontWeight.w600,
          ),
        );
    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: BrandColors.background,
        foregroundColor: BrandColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      dividerTheme: const DividerThemeData(
        color: BrandColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0C131B),
        hintStyle: const TextStyle(color: Color(0xFF718291)),
        labelStyle: const TextStyle(color: BrandColors.muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BrandColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BrandColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BrandColors.orange, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: 'NotoSans',
            fontFamilyFallback: ['NotoSansSC', 'NotoSansDevanagari'],
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          side: const BorderSide(color: BrandColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: BrandColors.orangeBright,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BrandColors.cardHigh,
        contentTextStyle: const TextStyle(color: BrandColors.text),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0D141C),
        indicatorColor: const Color(0xFF3B2310),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'NotoSans',
            fontFamilyFallback: const ['NotoSansSC', 'NotoSansDevanagari'],
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? BrandColors.orangeBright
                : BrandColors.muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? BrandColors.orange
                : BrandColors.muted,
          ),
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: Color(0xFF0D141C),
        indicatorColor: Color(0xFF3B2310),
        selectedIconTheme: IconThemeData(color: BrandColors.orange),
        unselectedIconTheme: IconThemeData(color: BrandColors.muted),
        selectedLabelTextStyle: TextStyle(
          color: BrandColors.orangeBright,
          fontWeight: FontWeight.w700,
          fontFamily: 'NotoSans',
          fontFamilyFallback: ['NotoSansSC', 'NotoSansDevanagari'],
        ),
        unselectedLabelTextStyle: TextStyle(
          color: BrandColors.muted,
          fontFamily: 'NotoSans',
          fontFamilyFallback: ['NotoSansSC', 'NotoSansDevanagari'],
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: BrandColors.cardHigh,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: BrandColors.border),
        ),
        textStyle: const TextStyle(color: BrandColors.text, fontSize: 12),
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        iconColor: BrandColors.orange,
        collapsedIconColor: BrandColors.muted,
        textColor: BrandColors.text,
        collapsedTextColor: BrandColors.text,
      ),
    );
  }
}
