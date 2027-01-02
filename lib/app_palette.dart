import 'package:material_ui/material_ui.dart';

/// The colours the app uses for pages, panels and text.
///
/// The light values are the colours the app has always used, so light mode
/// looks the same as before. The dark values are used in dark mode.
class AppPalette {
  final Color page;
  final Color surface;
  final Color searchFill;
  final Color text;
  final Color strongText;
  final Color mutedText;
  final Color faintText;
  final Color dimText;
  final Color noticeBackground;
  final Color noticeText;
  final Color noteBackground;
  final Color noteAccent;
  final Color infoBackground;
  final Color infoText;
  final Color successBackground;
  final Color errorBackground;
  final Color successAccent;
  final Color errorAccent;

  const AppPalette({
    required this.page,
    required this.surface,
    required this.searchFill,
    required this.text,
    required this.strongText,
    required this.mutedText,
    required this.faintText,
    required this.dimText,
    required this.noticeBackground,
    required this.noticeText,
    required this.noteBackground,
    required this.noteAccent,
    required this.infoBackground,
    required this.infoText,
    required this.successBackground,
    required this.errorBackground,
    required this.successAccent,
    required this.errorAccent,
  });

  static const light = AppPalette(
    page: Color(0xFFF7F7FA),
    surface: Colors.white,
    searchFill: Color(0xFFECEEF2),
    text: Colors.black87,
    strongText: Color(0xFF1E1B2E),
    mutedText: Colors.black54,
    faintText: Colors.black38,
    dimText: Colors.black26,
    noticeBackground: Color(0xFFFFF3CD),
    noticeText: Color(0xFF664D03),
    noteBackground: Color(0xFFFFF8E1),
    noteAccent: Color(0xFF8D6E00),
    infoBackground: Color(0xFFEAF2FF),
    infoText: Color(0xFF123A63),
    successBackground: Color(0xFFE8F5E9),
    errorBackground: Color(0xFFFDECEA),
    successAccent: Color(0xFF2E7D32),
    errorAccent: Color(0xFFB3261E),
  );

  static const dark = AppPalette(
    page: Color(0xFF121214),
    surface: Color(0xFF1E1E22),
    searchFill: Color(0xFF2A2A30),
    text: Color(0xFFEDEDF0),
    strongText: Color(0xFFEDEDF0),
    mutedText: Color(0xFFB4B4BC),
    faintText: Color(0xFF8A8A93),
    dimText: Color(0xFF5A5A62),
    noticeBackground: Color(0xFF3D3320),
    noticeText: Color(0xFFFFE08A),
    noteBackground: Color(0xFF332D1A),
    noteAccent: Color(0xFFFFCC4D),
    infoBackground: Color(0xFF1B2A3D),
    infoText: Color(0xFFBBD7F5),
    successBackground: Color(0xFF1E3A24),
    errorBackground: Color(0xFF4A1F1C),
    successAccent: Color(0xFF81C784),
    errorAccent: Color(0xFFF2B8B5),
  );

  static AppPalette forBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? dark : light;
  }

  static AppPalette of(BuildContext context) {
    return forBrightness(Theme.of(context).brightness);
  }
}

/// The app theme for light or dark mode.
ThemeData buildAppTheme(Brightness brightness) {
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: AppPalette.forBrightness(brightness).page,
    colorSchemeSeed: Colors.black,
    useMaterial3: true,
  );
}
