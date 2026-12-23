import 'package:flutter/foundation.dart' show LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'screens.dart';
import 'palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Make the bundled open font license visible in Flutter's license page.
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/LICENSE.txt');
    yield LicenseEntryWithLineBreaks(['Noto Nastaliq Urdu'], license);
  });
  runApp(HunarMandApp(store: LocalStore(prefs)));
}

class HunarMandApp extends StatelessWidget {
  const HunarMandApp({super.key, required this.store});
  final LocalStore store;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: deepGreen,
      primary: deepGreen,
      secondary: warmGold,
      surface: Colors.white,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'NotoNastaliqUrdu',
      scaffoldBackgroundColor: lightSurface,
      visualDensity: VisualDensity.standard,
    );

    return MaterialApp(
      title: 'ہنر مند پاکستان',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ur', 'PK'),
      supportedLocales: const [Locale('ur', 'PK'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      theme: base.copyWith(
        // Nastaliq descenders need generous line-height and control spacing.
        textTheme: base.textTheme.apply(
          bodyColor: const Color(0xFF18352B),
          displayColor: const Color(0xFF18352B),
        ).copyWith(
          bodyLarge: base.textTheme.bodyLarge!.copyWith(fontSize: 14, height: 1.55),
          bodyMedium: base.textTheme.bodyMedium!.copyWith(fontSize: 13, height: 1.5),
          bodySmall: base.textTheme.bodySmall!.copyWith(fontSize: 11, height: 1.45),
          titleSmall: base.textTheme.titleSmall!.copyWith(fontSize: 13, height: 1.5, fontWeight: FontWeight.w700),
          titleMedium: base.textTheme.titleMedium!.copyWith(fontSize: 15, height: 1.5, fontWeight: FontWeight.w700),
          titleLarge: base.textTheme.titleLarge!.copyWith(fontSize: 18, height: 1.5, fontWeight: FontWeight.w700),
          headlineSmall: base.textTheme.headlineSmall!.copyWith(fontSize: 20, height: 1.5, fontWeight: FontWeight.w700),
          labelLarge: base.textTheme.labelLarge!.copyWith(fontSize: 13, height: 1.45, fontWeight: FontWeight.w700),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFDDE6E0))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFDDE6E0))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: deepGreen, width: 1.6)),
        ),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        )),
        outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          side: const BorderSide(color: Color(0xFFD6E4DB)),
        )),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: deepGreen,
          contentTextStyle: const TextStyle(fontFamily: 'NotoNastaliqUrdu', color: Colors.white, height: 1.8),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFDDEEDC),
          height: 83,
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 11,
            height: 1.6,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w400,
            color: deepGreen,
          )),
        ),
      ),
      home: SplashGate(store: store),
    );
  }
}


class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.store});
  final LocalStore store;
  @override State<SplashGate> createState() => _SplashGateState();
}
class _SplashGateState extends State<SplashGate> {
  bool _showSplash = true;
  @override void initState() { super.initState(); Future.delayed(const Duration(milliseconds: 1100), () { if (mounted) setState(() => _showSplash = false); }); }
  @override Widget build(BuildContext context) {
    if (!_showSplash) return AppShell(store: widget.store);
    return Scaffold(backgroundColor: deepGreen, body: Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF087447), Color(0xFF06452D), Color(0xFF032E20)])), child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 108, height: 108, decoration: BoxDecoration(color: const Color(0xFF176D48), borderRadius: BorderRadius.circular(32), border: Border.all(color: const Color(0x66F6C56A), width: 1.5), boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 10))]), child: const Icon(Icons.handyman_rounded, size: 58, color: Color(0xFFFFC45C))), const SizedBox(height: 24), const Text('ہنر مند پاکستان', style: TextStyle(fontFamily: 'NotoNastaliqUrdu', fontSize: 27, height: 1.6, color: Colors.white, fontWeight: FontWeight.w700)), const SizedBox(height: 2), const Text('HUNAR MAND PAKISTAN', textDirection: TextDirection.ltr, style: TextStyle(fontFamily: 'Roboto', fontSize: 11, letterSpacing: 2.2, color: Color(0xFFE5F4E9))), const SizedBox(height: 24), Container(width: 48, height: 3, decoration: BoxDecoration(color: const Color(0xFFFFC45C), borderRadius: BorderRadius.circular(9))) ]))));
  }
}
