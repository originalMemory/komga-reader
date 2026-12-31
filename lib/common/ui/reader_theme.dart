import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/platform_value.dart';

import 'book_theme.dart';

ThemeData readerTheme(Brightness brightness, BookTheme style) {
  final colors = switch (style) {
    BookTheme.plain => _plainColors(brightness),
    BookTheme.jade => _jadeColors(brightness),
    BookTheme.orrery => _orreryColors(brightness),
    BookTheme.petal => _petalColors(brightness),
    BookTheme.tide => _tideColors(brightness),
    BookTheme.lantern => ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: const Color(0xff315344),
      primary: Color(brightness == Brightness.dark ? 0xffffcc83 : 0xff265342),
      onPrimary: Color(brightness == Brightness.dark ? 0xff39200a : 0xffffffff),
      primaryContainer: Color(brightness == Brightness.dark ? 0xff564128 : 0xffe2e9d8),
      onPrimaryContainer: Color(brightness == Brightness.dark ? 0xffffe6be : 0xff1f422f),
      secondary: Color(brightness == Brightness.dark ? 0xfff2a38b : 0xff953e2b),
      tertiary: Color(brightness == Brightness.dark ? 0xffafdbbd : 0xff865016),
      surface: style.paper(brightness == Brightness.dark),
      onSurface: Color(brightness == Brightness.dark ? 0xfff5efdc : 0xff24382e),
      surfaceTint: Colors.transparent,
    ),
    BookTheme.seasons => ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: const Color(0xff386b5c),
      primary: Color(brightness == Brightness.dark ? 0xffadd8bd : 0xff316657),
      primaryContainer: Color(brightness == Brightness.dark ? 0xff344d45 : 0xffe3eadd),
      onPrimaryContainer: Color(brightness == Brightness.dark ? 0xffe2f1d7 : 0xff224737),
      secondary: Color(brightness == Brightness.dark ? 0xffefad99 : 0xff993f30),
      tertiary: Color(brightness == Brightness.dark ? 0xffffcb80 : 0xff945021),
      surface: BookTheme.seasons.paper(brightness == Brightness.dark),
      onSurface: Color(brightness == Brightness.dark ? 0xfff2ebd9 : 0xff302e24),
      surfaceTint: Colors.transparent,
    ),
    BookTheme.folio => _folioColors(brightness),
  };
  return _controls(style, colors);
}

ColorScheme _plainColors(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final card = dark ? const Color(0xff222222) : Colors.white;
  final accent = BookTheme.plain.ink(dark);
  return ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: BookTheme.plain.ink(false),
    primary: accent,
    onPrimary: dark ? const Color(0xff1c2424) : Colors.white,
    primaryContainer: Color.alphaBlend(accent.withValues(alpha: .12), card),
    onPrimaryContainer: accent,
    secondary: Color(dark ? 0xffb4cdd2 : 0xff405e67),
    tertiary: Color(dark ? 0xffdfbf99 : 0xff81582f),
    surface: BookTheme.plain.paper(dark),
    surfaceContainerLow: card,
    surfaceContainer: Color(dark ? 0xff292929 : 0xfff1f1ef),
    surfaceContainerHigh: Color(dark ? 0xff303030 : 0xffececea),
    surfaceContainerHighest: Color(dark ? 0xff393939 : 0xffe3e4e1),
    onSurface: Color(dark ? 0xffeeeeec : 0xff1c2424),
    onSurfaceVariant: Color(dark ? 0xffbcbfbc : 0xff5e6664),
    outlineVariant: Color(dark ? 0xff393939 : 0xffe3e4e1),
    surfaceTint: Colors.transparent,
  );
}

ColorScheme _folioColors(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: const Color(0xff853622),
    primary: Color(dark ? 0xffffbb78 : 0xff853622),
    onPrimary: dark ? const Color(0xff402311) : Colors.white,
    primaryContainer: Color(dark ? 0xff6f3928 : 0xfff3d4ad),
    onPrimaryContainer: Color(dark ? 0xffffebcf : 0xff542216),
    secondary: Color(dark ? 0xff99cbb6 : 0xff305f55),
    tertiary: Color(dark ? 0xffffac65 : 0xffce7836),
    onTertiary: const Color(0xff271705),
    surface: Color(dark ? 0xff241c19 : 0xfffff7e9),
    onSurface: Color(dark ? 0xfff2e4ca : 0xff412c21),
    onSurfaceVariant: Color(dark ? 0xffd5bc98 : 0xff705747),
    shadow: const Color(0x38422612),
    surfaceTint: Colors.transparent,
  );
}

ColorScheme _tideColors(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  const seed = Color(0xff15558a);
  return ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: seed,
    primary: dark ? const Color(0xff99d5ff) : seed,
    onPrimary: dark ? const Color(0xff092e48) : Colors.white,
    primaryContainer: Color(dark ? 0xff234f76 : 0xffcde7fa),
    onPrimaryContainer: Color(dark ? 0xffdcefff : 0xff103c62),
    secondary: Color(dark ? 0xff81dadd : 0xff176974),
    tertiary: Color(dark ? 0xffffb47d : 0xffe7774e),
    onTertiary: const Color(0xff301407),
    surface: Color(dark ? 0xff102439 : 0xfff3f8fb),
    onSurface: Color(dark ? 0xffdcebf6 : 0xff18344f),
    onSurfaceVariant: Color(dark ? 0xffabc3d8 : 0xff4e6980),
    shadow: const Color(0x30092848),
    surfaceTint: Colors.transparent,
  );
}

ColorScheme _orreryColors(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  const seed = Color(0xff5a437f);
  return ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    primary: dark ? const Color(0xffceb6fc) : seed,
    onPrimary: dark ? const Color(0xff27183f) : Colors.white,
    primaryContainer: Color(dark ? 0xff50416c : 0xffe1d8f0),
    secondary: Color(dark ? 0xffebc37f : 0xff805720),
    tertiary: Color(dark ? 0xfff6c370 : 0xffd39736),
    onTertiary: const Color(0xff351b10),
    surface: Color(dark ? 0xff19162c : 0xfff6f2ff),
    onSurface: Color(dark ? 0xffe9e1f6 : 0xff302440),
    shadow: seed.withValues(alpha: .18),
    surfaceTint: Colors.transparent,
  );
}

ColorScheme _petalColors(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  const seed = Color(0xff963e5b);
  return ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    primary: dark ? const Color(0xffffb0c5) : seed,
    onPrimary: dark ? const Color(0xff4b172a) : Colors.white,
    primaryContainer: Color(dark ? 0xff68374e : 0xfff7d4de),
    secondary: Color(dark ? 0xffffbfab : 0xff994056),
    tertiary: Color(dark ? 0xffffad91 : 0xffe67c55),
    onTertiary: const Color(0xff351b10),
    surface: Color(dark ? 0xff281825 : 0xfffff6f3),
    onSurface: Color(dark ? 0xfff6e4e9 : 0xff4a2934),
    shadow: seed.withValues(alpha: .18),
    surfaceTint: Colors.transparent,
  );
}

ColorScheme _jadeColors(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: const Color(0xFF246E65),
    primary: dark ? const Color(0xFF96D9C9) : const Color(0xFF19665E),
    onPrimary: dark ? const Color(0xFF092F30) : Colors.white,
    primaryContainer: dark ? const Color(0xFF214445) : const Color(0xFFD9EDE6),
    onPrimaryContainer: dark ? const Color(0xFFBCF0E2) : const Color(0xFF114F48),
    secondary: dark ? const Color(0xFF91C9D3) : const Color(0xFF366E79),
    onSecondary: dark ? const Color(0xFF0B313C) : Colors.white,
    secondaryContainer: dark ? const Color(0xC2284351) : const Color(0xB8DCECF0),
    onSecondaryContainer: dark ? const Color(0xFFC9EAF4) : const Color(0xFF224F5D),
    tertiary: dark ? const Color(0xFFFFBD81) : const Color(0xFFF39B55),
    onTertiary: const Color(0xFF40200C),
    tertiaryContainer: dark ? const Color(0xFF583C30) : const Color(0xFFFFE5CD),
    onTertiaryContainer: dark ? const Color(0xFFFFD7B7) : const Color(0xFF834219),
    surface: dark ? const Color(0xFF111C26) : const Color(0xFFF7F8F3),
    onSurface: dark ? const Color(0xFFE7EFEE) : const Color(0xFF1E3334),
    onSurfaceVariant: dark ? const Color(0xFFA4B9BE) : const Color(0xFF53696B),
    surfaceContainerLowest: dark ? const Color(0xFF101923) : Colors.white,
    surfaceContainerLow: dark ? const Color(0xFF182632) : const Color(0xFFFFFEFA),
    surfaceContainer: dark ? const Color(0xFF1D2D3A) : const Color(0xFFEFF3EE),
    surfaceContainerHigh: dark ? const Color(0xFF233644) : const Color(0xFFE7EEEA),
    surfaceContainerHighest: dark ? const Color(0xFF2B404C) : const Color(0xFFDDE8E4),
    outline: dark ? const Color(0xFF7E989E) : const Color(0xFF758984),
    outlineVariant: dark ? const Color(0xFF324651) : const Color(0xFFD6E1DC),
    shadow: const Color(0x260C2628),
    error: dark ? const Color(0xFFFFA69B) : const Color(0xFFAC4138),
    surfaceTint: Colors.transparent,
  );
}

ThemeData _controls(BookTheme style, ColorScheme colors) {
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: colors.outlineVariant),
  );
  return ThemeData(
    extensions: [style],
    fontFamily: platformFont,
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    hoverColor: colors.primary.withValues(alpha: .07),
    chipTheme: ChipThemeData(backgroundColor: colors.surfaceContainerLow.withValues(alpha: .56)),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.surfaceContainerLow.withValues(alpha: .97),
      shadowColor: colors.shadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    tooltipTheme: isDesktop
        ? TooltipThemeData(
            waitDuration: const Duration(milliseconds: 400),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            textStyle: platformTextStyle(fontSize: 13, color: colors.onSurface),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow.withValues(alpha: .94),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.outlineVariant),
              boxShadow: [BoxShadow(color: colors.shadow, blurRadius: 10, offset: const Offset(0, 3))],
            ),
          )
        : null,
    dividerTheme: DividerThemeData(color: colors.outlineVariant, thickness: .7, space: 1),
    tabBarTheme: TabBarThemeData(
      indicatorColor: colors.primary,
      dividerColor: Colors.transparent,
      labelColor: colors.primary,
      unselectedLabelColor: colors.onSurfaceVariant,
      labelStyle: platformTextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      unselectedLabelStyle: platformTextStyle(fontSize: 15, fontWeight: FontWeight.w500),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow.withValues(alpha: .58),
      prefixIconColor: colors.primary,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(borderSide: BorderSide(color: colors.primary, width: 1.5)),
      errorBorder: field.copyWith(borderSide: BorderSide(color: colors.error)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 46),
        backgroundBuilder: (_, states, child) => states.contains(WidgetState.disabled)
            ? child!
            : Ink(
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(15)),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x20FFFFFF), Color(0x00000000), Color(0x10000000)],
                  ),
                ),
                child: child,
              ),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        textStyle: platformTextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: colors.primary,
      titleTextStyle: platformTextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.onSurface),
      subtitleTextStyle: platformTextStyle(fontSize: 13, color: colors.onSurfaceVariant),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: colors.primary,
      inactiveTrackColor: colors.primaryContainer,
      thumbColor: colors.primary,
      trackHeight: 4,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceContainerLow.withValues(alpha: .96),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: colors.surfaceContainerLow.withValues(alpha: .96)),
  );
}
