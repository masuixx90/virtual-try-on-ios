import 'package:flutter/material.dart';

class AccentPreset {
  const AccentPreset(this.name, this.color);
  final String name;
  final Color color;
}

const List<AccentPreset> kAccentPresets = [
  AccentPreset('香槟金', Color(0xFFC9A86A)),
  AccentPreset('墨玉绿', Color(0xFF4E8C74)),
  AccentPreset('绯樱红', Color(0xFFC2605F)),
  AccentPreset('雾霭蓝', Color(0xFF6B8FB5)),
  AccentPreset('紫檀', Color(0xFF9A7BB5)),
];

const Color kGold = Color(0xFFC9A86A);

@immutable
class VestiaTokens extends ThemeExtension<VestiaTokens> {
  const VestiaTokens({
    required this.isDark,
    required this.bg,
    required this.bgDeep,
    required this.surface,
    required this.surfaceHi,
    required this.canvas,
    required this.text,
    required this.textSoft,
    required this.muted,
    required this.line,
    required this.lineStrong,
    required this.glass,
    required this.glassStrong,
    required this.sheet,
    required this.handle,
    required this.progressTrack,
    required this.shadow,
    required this.accent,
  });

  final bool isDark;
  final Color bg;
  final Color bgDeep;
  final Color surface;
  final Color surfaceHi;
  final Color canvas;
  final Color text;
  final Color textSoft;
  final Color muted;
  final Color line;
  final Color lineStrong;
  final Color glass;
  final Color glassStrong;
  final Color sheet;
  final Color handle;
  final Color progressTrack;
  final Color shadow;
  final Color accent;

  Color get accentSoft => accent.withValues(alpha: 0.16);
  Color get accentBorder => accent.withValues(alpha: 0.40);
  Color get accentGlow => accent.withValues(alpha: 0.32);
  Color get onAccent => const Color(0xFF101012);

  static VestiaTokens dark(Color accent) => VestiaTokens(
        isDark: true,
        bg: const Color(0xFF0B0B0E),
        bgDeep: const Color(0xFF060607),
        surface: const Color(0xFF15151B),
        surfaceHi: const Color(0xFF1E1E26),
        canvas: const Color(0xFF101015),
        text: const Color(0xFFF5F2EC),
        textSoft: const Color(0xFFB9B5AC),
        muted: const Color(0xFF7C7972),
        line: const Color(0x14FFFFFF),
        lineStrong: const Color(0x26FFFFFF),
        glass: const Color(0x0DFFFFFF),
        glassStrong: const Color(0x14FFFFFF),
        sheet: const Color(0xF716161C),
        handle: const Color(0x38FFFFFF),
        progressTrack: const Color(0x2EFFFFFF),
        shadow: const Color(0x80000000),
        accent: accent,
      );

  static VestiaTokens light(Color accent) => VestiaTokens(
        isDark: false,
        bg: const Color(0xFFF5F1EA),
        bgDeep: const Color(0xFFECE6DC),
        surface: const Color(0xFFFFFFFF),
        surfaceHi: const Color(0xFFFFFFFF),
        canvas: const Color(0xFFEFEAE1),
        text: const Color(0xFF1B1916),
        textSoft: const Color(0xFF555049),
        muted: const Color(0xFF8E887E),
        line: const Color(0x14000000),
        lineStrong: const Color(0x21000000),
        glass: const Color(0x0D000000),
        glassStrong: const Color(0x14000000),
        sheet: const Color(0xFAFFFFFF),
        handle: const Color(0x33000000),
        progressTrack: const Color(0x1F000000),
        shadow: const Color(0x24000000),
        accent: accent,
      );

  @override
  VestiaTokens copyWith({Color? accent}) =>
      isDark ? VestiaTokens.dark(accent ?? this.accent) : VestiaTokens.light(accent ?? this.accent);

  @override
  VestiaTokens lerp(ThemeExtension<VestiaTokens>? other, double t) {
    if (other is! VestiaTokens) return this;
    return VestiaTokens(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: Color.lerp(bg, other.bg, t)!,
      bgDeep: Color.lerp(bgDeep, other.bgDeep, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceHi: Color.lerp(surfaceHi, other.surfaceHi, t)!,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      text: Color.lerp(text, other.text, t)!,
      textSoft: Color.lerp(textSoft, other.textSoft, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      glassStrong: Color.lerp(glassStrong, other.glassStrong, t)!,
      sheet: Color.lerp(sheet, other.sheet, t)!,
      handle: Color.lerp(handle, other.handle, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
    );
  }
}

extension VestiaThemeX on BuildContext {
  VestiaTokens get v => Theme.of(this).extension<VestiaTokens>()!;
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get txt => Theme.of(this).textTheme;
}

class AppTheme {
  static ThemeData build({required bool dark, required Color accent}) {
    final t = dark ? VestiaTokens.dark(accent) : VestiaTokens.light(accent);
    final base = ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: t.bg,
      canvasColor: t.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: dark ? Brightness.dark : Brightness.light,
        surface: t.surface,
        primary: accent,
      ),
    );
    final textTheme = base.textTheme
        .apply(bodyColor: t.text, displayColor: t.text)
        .copyWith(
          displayLarge: TextStyle(fontSize: 44, fontWeight: FontWeight.w200, letterSpacing: 8, color: t.text),
          headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: 0.4, color: t.text),
          titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: t.text),
          titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: t.text),
          bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: t.textSoft),
          bodySmall: TextStyle(fontSize: 12, height: 1.4, color: t.muted),
          labelSmall: TextStyle(fontSize: 10, letterSpacing: 1.6, color: t.muted),
        );
    return base.copyWith(
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      extensions: [t],
      dividerTheme: DividerThemeData(color: t.line, thickness: 0.7, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: t.text),
        titleTextStyle: textTheme.titleMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.sheet,
        modalBackgroundColor: t.sheet,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.surfaceHi,
        contentTextStyle: TextStyle(color: t.text, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.glass,
        hintStyle: TextStyle(color: t.muted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: t.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: t.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: t.accentBorder),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.accent,
        selectionColor: t.accentSoft,
        selectionHandleColor: t.accent,
      ),
    );
  }
}
