import 'package:flutter/material.dart';

abstract final class Brand {
  static const yellow = Color(0xFFF5C518);
  static const green = Color(0xFF0B7A52);
  static const mint = Color(0xFF4FD1A0);
  static const ink = Color(0xFF17131F);
  static const plum = Color(0xFF150826); // dark background
  static const plumCard = Color(0xFF22103B);
  static const plumLine = Color(0xFF4C2F75);
  static const violet = Color(0xFF7C3AED);
  static const coral = Color(0xFFE11D48);
}

/// Colour and icon for each category. Unknown names fall back to the "Other" style.
(Color, IconData) categoryStyle(String name) => switch (name) {
      'All' => (const Color(0xFFB45309), Icons.apps),
      'Mobiles' => (const Color(0xFF2563EB), Icons.smartphone),
      'Computers' => (const Color(0xFF7C3AED), Icons.laptop_mac),
      'Electronics' => (const Color(0xFF0E7490), Icons.headphones),
      'Vehicles' => (const Color(0xFFDC2626), Icons.directions_car),
      'Furniture' => (const Color(0xFF92400E), Icons.chair),
      'Home Appliances' => (const Color(0xFF0F766E), Icons.kitchen),
      'Fashion' => (const Color(0xFFDB2777), Icons.checkroom),
      'Books' => (const Color(0xFF4F46E5), Icons.menu_book),
      'Sports' => (const Color(0xFF15803D), Icons.sports_soccer),
      _ => (const Color(0xFF475569), Icons.category),
    };

/// Menus and dropdowns are tinted so they stand out from the page behind them.
Color menuColor(BuildContext context) => Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF4B2A7B)
    : const Color(0xFFFFF1BF);

List<BoxShadow> cardShadow(BuildContext context, [Color? tint]) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return [
    BoxShadow(
      color: (tint ?? (dark ? Colors.black : const Color(0xFF6B4E00)))
          .withValues(alpha: dark ? 0.55 : 0.18),
      blurRadius: 16,
      offset: const Offset(0, 7),
    ),
  ];
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = dark ? Brand.plum : Colors.white;
  final card = dark ? Brand.plumCard : Colors.white;
  final line = dark ? Brand.plumLine : const Color(0xFFEDE9E0);
  final text = dark ? const Color(0xFFF6F1FF) : Brand.ink;

  final scheme = ColorScheme.fromSeed(seedColor: Brand.yellow, brightness: brightness).copyWith(
    primary: Brand.yellow,
    onPrimary: Brand.ink,
    primaryContainer: dark ? const Color(0xFF4A3A08) : const Color(0xFFFFF3C4),
    onPrimaryContainer: dark ? const Color(0xFFFFE69A) : Brand.ink,
    secondary: dark ? Brand.mint : Brand.green,
    onSecondary: dark ? Brand.plum : Colors.white,
    secondaryContainer: dark ? const Color(0xFF12402F) : const Color(0xFFE3F4EC),
    onSecondaryContainer: dark ? const Color(0xFFCFF5E5) : Brand.green,
    surface: background,
    onSurface: text,
    surfaceContainerLow: card,
    surfaceContainer: card,
    surfaceContainerHigh: card,
    outlineVariant: line,
  );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Manrope');
  TextStyle serif(TextStyle? s) =>
      s!.copyWith(fontFamily: 'Arimo', fontWeight: FontWeight.w700, color: text);
  final radius = BorderRadius.circular(16);
  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: c, width: w));
  const buttonSize = Size(64, 54);
  final buttonShape = RoundedRectangleBorder(borderRadius: radius);
  const buttonText = TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w700, fontSize: 15);

  return base.copyWith(
    scaffoldBackgroundColor: background,
    canvasColor: dark ? const Color(0xFF4B2A7B) : const Color(0xFFFFF1BF),
    popupMenuTheme: PopupMenuThemeData(
      color: dark ? const Color(0xFF4B2A7B) : const Color(0xFFFFF1BF),
      elevation: 12,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    textTheme: base.textTheme.copyWith(
      headlineMedium: serif(base.textTheme.headlineMedium),
      headlineSmall: serif(base.textTheme.headlineSmall),
      titleLarge: serif(base.textTheme.titleLarge),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: serif(base.textTheme.titleLarge),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? Brand.plumCard : const Color(0xFFFAF9F5),
      border: border(line),
      enabledBorder: border(line),
      focusedBorder: border(Brand.yellow, 1.8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, shape: buttonShape, textStyle: buttonText),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: buttonText,
        foregroundColor: scheme.secondary,
        side: BorderSide(color: scheme.secondary),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: scheme.secondary),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: card,
      selectedColor: scheme.primaryContainer,
      side: BorderSide(color: line),
      shape: const StadiumBorder(),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: background,
      indicatorColor: Brand.yellow,
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? Brand.ink : scheme.secondary)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: background,
      indicatorColor: Brand.yellow,
      selectedIconTheme: const IconThemeData(color: Brand.ink),
      unselectedIconTheme: IconThemeData(color: scheme.secondary),
    ),
    dividerTheme: DividerThemeData(color: line),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
