import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';

const gutter = 20.0;
const corners = BorderRadius.all(Radius.circular(20));

ThemeData fieldTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final paper = dark ? const Color(0xff101918) : const Color(0xfffafaf6);
  final ink = dark ? const Color(0xffeef6f4) : const Color(0xff132f29);
  final teal = dark ? const Color(0xff77daca) : const Color(0xff145e50);
  final colors = ColorScheme.fromSeed(seedColor: teal, brightness: brightness).copyWith(
    primary: teal,
    onPrimary: dark ? paper : Colors.white,
    surface: paper,
    onSurface: ink,
    surfaceContainerLowest: dark ? const Color(0xff192523) : Colors.white,
    primaryContainer: dark ? const Color(0xff193e38) : const Color(0xffe1efe6),
    onSurfaceVariant: dark ? const Color(0xffaec1bc) : const Color(0xff536762),
    outlineVariant: dark ? const Color(0xff354643) : const Color(0xffd6e1de),
    error: dark ? const Color(0xffffb4ac) : const Color(0xffac3229),
  );
  final base = ThemeData(colorScheme: colors, scaffoldBackgroundColor: paper);
  final border = UnderlineInputBorder(borderSide: BorderSide(color: colors.outlineVariant));
  return base.copyWith(
    dividerColor: colors.outlineVariant,
    textTheme: base.textTheme.copyWith(
      headlineLarge: TextStyle(
        fontFamily: defaultTargetPlatform == TargetPlatform.iOS ? "Times New Roman" : "serif",
        fontSize: 42,
        height: 1.15,
        fontWeight: FontWeight.w500,
        letterSpacing: -1.6,
        color: ink,
      ),
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.5, color: ink),
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: ink),
      bodyLarge: TextStyle(fontSize: 16, height: 1.4, color: ink),
      bodyMedium: TextStyle(fontSize: 14, height: 1.4, color: colors.onSurfaceVariant),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: false,
      fillColor: colors.surfaceContainerLowest,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: BorderSide(color: teal, width: 2)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

class Footer extends StatelessWidget {
  const Footer(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(gutter, 12, gutter, 16),
    child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.4, child: child),
  );
}
