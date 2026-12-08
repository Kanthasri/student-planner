import 'package:flutter/material.dart';

/// Builds accessible Material 3 themes with standard and high-contrast variants,
/// generous tap targets, and clear focus indicators.
class AppTheme {
  static const Color _seedBlue = Color(0xFF1D4ED8);
  static const Color _accentTeal = Color(0xFF0F766E);

  static ThemeData buildLight({
    required bool highContrast,
    required bool reduceMotion,
  }) {
    final scheme = highContrast
        ? const ColorScheme(
            brightness: Brightness.light,
            primary: Color(0xFF002B80),
            onPrimary: Colors.white,
            primaryContainer: Color(0xFFD6E4FF),
            onPrimaryContainer: Color(0xFF00143D),
            secondary: Color(0xFF004D40),
            onSecondary: Colors.white,
            secondaryContainer: Color(0xFFC2F0E8),
            onSecondaryContainer: Color(0xFF00201A),
            error: Color(0xFF990000),
            onError: Colors.white,
            errorContainer: Color(0xFFFFDAD6),
            onErrorContainer: Color(0xFF410002),
            surface: Colors.white,
            onSurface: Color(0xFF0B0F19),
            surfaceContainerHighest: Color(0xFFE2E8F0),
            onSurfaceVariant: Color(0xFF1E293B),
            outline: Color(0xFF0F172A),
            outlineVariant: Color(0xFF475569),
          )
        : ColorScheme.fromSeed(
            seedColor: _seedBlue,
            secondary: _accentTeal,
            brightness: Brightness.light,
          );

    return _baseTheme(
      scheme: scheme,
      highContrast: highContrast,
      reduceMotion: reduceMotion,
    );
  }

  static ThemeData buildDark({
    required bool highContrast,
    required bool reduceMotion,
  }) {
    final scheme = highContrast
        ? const ColorScheme(
            brightness: Brightness.dark,
            primary: Color(0xFFA8C7FA),
            onPrimary: Color(0xFF001945),
            primaryContainer: Color(0xFF003B99),
            onPrimaryContainer: Colors.white,
            secondary: Color(0xFF80CBC4),
            onSecondary: Color(0xFF00251F),
            secondaryContainer: Color(0xFF005B4F),
            onSecondaryContainer: Colors.white,
            error: Color(0xFFFFB4AB),
            onError: Color(0xFF690005),
            errorContainer: Color(0xFF93000A),
            onErrorContainer: Colors.white,
            surface: Color(0xFF000000),
            onSurface: Colors.white,
            surfaceContainerHighest: Color(0xFF1C2331),
            onSurfaceVariant: Color(0xFFE2E8F0),
            outline: Colors.white,
            outlineVariant: Color(0xFF94A3B8),
          )
        : ColorScheme.fromSeed(
            seedColor: _seedBlue,
            secondary: _accentTeal,
            brightness: Brightness.dark,
          );

    return _baseTheme(
      scheme: scheme,
      highContrast: highContrast,
      reduceMotion: reduceMotion,
    );
  }

  static ThemeData _baseTheme({
    required ColorScheme scheme,
    required bool highContrast,
    required bool reduceMotion,
  }) {
    final borderWidth = highContrast ? 2.0 : 1.0;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      cardTheme: CardThemeData(
        elevation: highContrast ? 0 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: highContrast ? scheme.outline : scheme.outlineVariant.withValues(alpha: 0.45),
            width: borderWidth,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outline, width: borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: highContrast ? scheme.outline : scheme.outlineVariant,
            width: borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 2.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: BorderSide(
            color: highContrast ? scheme.outline : scheme.outlineVariant,
            width: borderWidth,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),
      pageTransitionsTheme: reduceMotion
          ? const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: _NoAnimationPageTransitionsBuilder(),
                TargetPlatform.iOS: _NoAnimationPageTransitionsBuilder(),
                TargetPlatform.macOS: _NoAnimationPageTransitionsBuilder(),
                TargetPlatform.linux: _NoAnimationPageTransitionsBuilder(),
                TargetPlatform.windows: _NoAnimationPageTransitionsBuilder(),
              },
            )
          : const PageTransitionsTheme(),
    );
  }
}

class _NoAnimationPageTransitionsBuilder extends PageTransitionsBuilder {
  const _NoAnimationPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

