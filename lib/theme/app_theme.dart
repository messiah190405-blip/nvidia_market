import 'package:flutter/material.dart';

/// Centralized color & architectural geometry tokens for Nvidia Market's
/// "Precision Silicon Studio" design.
/// Supports both humanized Studio Alabaster (light) and Precision Obsidian (dark).
@immutable
class NvidiaPalette extends ThemeExtension<NvidiaPalette> {
  const NvidiaPalette({
    required this.isDark,
    required this.canvas,
    required this.surfaceCard,
    required this.surfaceElevated,
    required this.surfaceHighlight,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.borderHairline,
    required this.signalGreen,
    required this.signalGreenDeep,
    required this.amberWarn,
    required this.amberSurface,
    required this.crimsonAlert,
    required this.crimsonSurface,
    required this.cobaltInfo,
    required this.cobaltSurface,
    required this.slipPaper,
    required this.slipInk,
  });

  final bool isDark;
  final Color canvas;
  final Color surfaceCard;
  final Color surfaceElevated;
  final Color surfaceHighlight;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color borderHairline;
  final Color signalGreen;
  final Color signalGreenDeep;
  final Color amberWarn;
  final Color amberSurface;
  final Color crimsonAlert;
  final Color crimsonSurface;
  final Color cobaltInfo;
  final Color cobaltSurface;
  final Color slipPaper;
  final Color slipInk;

  /// Sharp architectural radii used consistently across the entire studio.
  static const double radiusCard = 6;
  static const double radiusInner = 4;
  static const double radiusControl = 6;
  static const double radiusModal = 8;
  static const double radiusTag = 3;

  static const light = NvidiaPalette(
    isDark: false,
    canvas: Color(0xFFF3F5F0),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFE9EDE4),
    surfaceHighlight: Color(0xFFE4F2CE),
    inkPrimary: Color(0xFF111611),
    inkSecondary: Color(0xFF475045),
    inkMuted: Color(0xFF747D71),
    borderHairline: Color(0xFFD5DBD0),
    signalGreen: Color(0xFF76B900),
    signalGreenDeep: Color(0xFF284D00),
    amberWarn: Color(0xFFB4690E),
    amberSurface: Color(0xFFFEF3DF),
    crimsonAlert: Color(0xFFC0392B),
    crimsonSurface: Color(0xFFFDECEB),
    cobaltInfo: Color(0xFF1E56C5),
    cobaltSurface: Color(0xFFEAF1FE),
    slipPaper: Color(0xFFFCFDF9),
    slipInk: Color(0xFF111611),
  );

  static const dark = NvidiaPalette(
    isDark: true,
    canvas: Color(0xFF0C0F0C),
    surfaceCard: Color(0xFF141914),
    surfaceElevated: Color(0xFF1D241D),
    surfaceHighlight: Color(0xFF1E2F12),
    inkPrimary: Color(0xFFF2F4EF),
    inkSecondary: Color(0xFFA6B0A3),
    inkMuted: Color(0xFF737D70),
    borderHairline: Color(0xFF293228),
    signalGreen: Color(0xFF82C91E),
    signalGreenDeep: Color(0xFFB9EC6F),
    amberWarn: Color(0xFFF59E0B),
    amberSurface: Color(0xFF2E2311),
    crimsonAlert: Color(0xFFEF6458),
    crimsonSurface: Color(0xFF331917),
    cobaltInfo: Color(0xFF60A5FA),
    cobaltSurface: Color(0xFF16253A),
    slipPaper: Color(0xFF161B16),
    slipInk: Color(0xFFF2F4EF),
  );

  @override
  NvidiaPalette copyWith({
    bool? isDark,
    Color? canvas,
    Color? surfaceCard,
    Color? surfaceElevated,
    Color? surfaceHighlight,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? borderHairline,
    Color? signalGreen,
    Color? signalGreenDeep,
    Color? amberWarn,
    Color? amberSurface,
    Color? crimsonAlert,
    Color? crimsonSurface,
    Color? cobaltInfo,
    Color? cobaltSurface,
    Color? slipPaper,
    Color? slipInk,
  }) {
    return NvidiaPalette(
      isDark: isDark ?? this.isDark,
      canvas: canvas ?? this.canvas,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceHighlight: surfaceHighlight ?? this.surfaceHighlight,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      borderHairline: borderHairline ?? this.borderHairline,
      signalGreen: signalGreen ?? this.signalGreen,
      signalGreenDeep: signalGreenDeep ?? this.signalGreenDeep,
      amberWarn: amberWarn ?? this.amberWarn,
      amberSurface: amberSurface ?? this.amberSurface,
      crimsonAlert: crimsonAlert ?? this.crimsonAlert,
      crimsonSurface: crimsonSurface ?? this.crimsonSurface,
      cobaltInfo: cobaltInfo ?? this.cobaltInfo,
      cobaltSurface: cobaltSurface ?? this.cobaltSurface,
      slipPaper: slipPaper ?? this.slipPaper,
      slipInk: slipInk ?? this.slipInk,
    );
  }

  @override
  NvidiaPalette lerp(ThemeExtension<NvidiaPalette>? other, double t) {
    if (other is! NvidiaPalette) return this;
    return NvidiaPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceHighlight: Color.lerp(surfaceHighlight, other.surfaceHighlight, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      borderHairline: Color.lerp(borderHairline, other.borderHairline, t)!,
      signalGreen: Color.lerp(signalGreen, other.signalGreen, t)!,
      signalGreenDeep: Color.lerp(signalGreenDeep, other.signalGreenDeep, t)!,
      amberWarn: Color.lerp(amberWarn, other.amberWarn, t)!,
      amberSurface: Color.lerp(amberSurface, other.amberSurface, t)!,
      crimsonAlert: Color.lerp(crimsonAlert, other.crimsonAlert, t)!,
      crimsonSurface: Color.lerp(crimsonSurface, other.crimsonSurface, t)!,
      cobaltInfo: Color.lerp(cobaltInfo, other.cobaltInfo, t)!,
      cobaltSurface: Color.lerp(cobaltSurface, other.cobaltSurface, t)!,
      slipPaper: Color.lerp(slipPaper, other.slipPaper, t)!,
      slipInk: Color.lerp(slipInk, other.slipInk, t)!,
    );
  }
}

extension NvidiaPaletteContext on BuildContext {
  NvidiaPalette get palette =>
      Theme.of(this).extension<NvidiaPalette>() ?? NvidiaPalette.light;
}

class AppTheme {
  static ThemeData build({required bool isDark}) {
    final p = isDark ? NvidiaPalette.dark : NvidiaPalette.light;
    final brightness = isDark ? Brightness.dark : Brightness.light;

    final baseScheme = ColorScheme(
      brightness: brightness,
      primary: p.signalGreen,
      onPrimary: isDark ? const Color(0xFF0C0F0C) : Colors.white,
      primaryContainer: p.surfaceHighlight,
      onPrimaryContainer: p.signalGreenDeep,
      secondary: p.inkSecondary,
      onSecondary: Colors.white,
      secondaryContainer: p.surfaceElevated,
      onSecondaryContainer: p.inkPrimary,
      surface: p.surfaceCard,
      onSurface: p.inkPrimary,
      error: p.crimsonAlert,
      onError: Colors.white,
      outline: p.borderHairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: p.canvas,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.surfaceCard,
        foregroundColor: p.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: p.borderHairline, width: 1)),
      ),
      cardTheme: CardThemeData(
        color: p.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusCard),
          side: BorderSide(color: p.borderHairline, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusModal),
          side: BorderSide(color: p.borderHairline, width: 1),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.canvas,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(NvidiaPalette.radiusModal),
          ),
          side: BorderSide(color: p.borderHairline),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surfaceCard,
        selectedColor: p.surfaceHighlight,
        side: BorderSide(color: p.borderHairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusInner),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: p.surfaceCard,
          selectedBackgroundColor: p.surfaceHighlight,
          selectedForegroundColor: p.signalGreenDeep,
          foregroundColor: p.inkSecondary,
          side: BorderSide(color: p.borderHairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surfaceCard,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.surfaceHighlight,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? p.signalGreenDeep : p.inkSecondary,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceCard,
        hintStyle: TextStyle(color: p.inkMuted, fontSize: 13.5),
        labelStyle: TextStyle(color: p.inkSecondary, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
          borderSide: BorderSide(color: p.borderHairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
          borderSide: BorderSide(color: p.borderHairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
          borderSide: BorderSide(color: p.signalGreen, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.signalGreen,
          foregroundColor: isDark ? const Color(0xFF0C0F0C) : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.inkPrimary,
          side: BorderSide(color: p.borderHairline),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.signalGreenDeep,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NvidiaPalette.radiusControl),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.borderHairline,
        thickness: 1,
        space: 1,
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: p.inkPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          fontSize: 23,
        ),
        titleLarge: TextStyle(
          color: p.inkPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          fontSize: 18.5,
        ),
        titleMedium: TextStyle(
          color: p.inkPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
        bodyMedium: TextStyle(color: p.inkSecondary, fontSize: 13.5, height: 1.4),
        labelMedium: TextStyle(
          color: p.inkMuted,
          fontWeight: FontWeight.w700,
          fontSize: 11.5,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
