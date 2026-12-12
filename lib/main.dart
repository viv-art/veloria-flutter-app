import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'features/authentication/screens/onboarding.dart';
// import 'features/authentication/screens/glassy_splash_page.dart';
import 'firebase_options.dart';
import 'localization/app_translations.dart';
import 'web_background.dart';

// Existing Veloria colours retained for compatibility
const Color veloriaDeepGreen = Color(0xFF143601);
const Color veloriaCardGreen = Color(0xFF214D13);
const Color veloriaAccentGreen = Color(0xFFA8D98B);
const Color veloriaSoftGreen = Color(0xFFDCECCF);

// =====================================================
// THEME CONTROLLER
// =====================================================

class ThemeController extends GetxController {
  static ThemeController get to => Get.find<ThemeController>();

  final GetStorage storage = GetStorage();

  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;

  @override
  void onInit() {
    super.onInit();
    loadTheme();
  }

  void loadTheme() {
    final savedMode = storage.read<String>('themeMode');

    if (savedMode != null) {
      switch (savedMode) {
        case 'light':
          themeMode.value = ThemeMode.light;
          break;
        case 'dark':
          themeMode.value = ThemeMode.dark;
          break;
        case 'system':
          themeMode.value = ThemeMode.system;
          break;
        default:
          themeMode.value = ThemeMode.system;
      }
    } else {
      final oldPreference = storage.read<bool>('isDarkMode');

      if (oldPreference != null) {
        themeMode.value = oldPreference ? ThemeMode.dark : ThemeMode.light;
      } else {
        themeMode.value = ThemeMode.system;
      }
    }

    _updateWebBackground();
  }

  Future<void> changeTheme(ThemeMode mode) async {
    themeMode.value = mode;

    String savedMode;

    switch (mode) {
      case ThemeMode.light:
        savedMode = 'light';
        break;
      case ThemeMode.dark:
        savedMode = 'dark';
        break;
      case ThemeMode.system:
        savedMode = 'system';
        break;
    }

    await storage.write('themeMode', savedMode);
    _updateWebBackground();
  }

  void _updateWebBackground() {
    final isDark = themeMode.value == ThemeMode.dark ||
        (themeMode.value == ThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark);

    setWebBackgroundColor(isDark ? '#000000' : '#FFFFFF');
  }
}

// =====================================================
// MAIN
// =====================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await GetStorage.init();

  Get.put(ThemeController());

  runApp(const MyApp());
}

// =====================================================
// LIGHT THEME
// =====================================================

final ThemeData veloriaLightTheme = ThemeData(
  brightness: Brightness.light,
  scaffoldBackgroundColor: Colors.white,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Colors.black,
    brightness: Brightness.light,
  ).copyWith(
    surface: Colors.white,
    primary: Colors.black,
    onPrimary: Colors.white,
    onSurface: Colors.black,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: Colors.black,
    elevation: 0,
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    ),
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: Colors.black),
    bodyMedium: TextStyle(color: Colors.black),
    bodySmall: TextStyle(color: Colors.black),
  ),
  iconTheme: const IconThemeData(color: Colors.black),
);

// =====================================================
// DARK THEME
// =====================================================

final ThemeData veloriaDarkTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: Colors.black,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Colors.white,
    brightness: Brightness.dark,
  ).copyWith(
    surface: const Color(0xFF111111),
    primary: Colors.white,
    onPrimary: Colors.black,
    onSurface: Colors.white,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.black,
    foregroundColor: Colors.white,
    elevation: 0,
  ),
  cardTheme: CardThemeData(
    color: const Color(0xFF111111),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    ),
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: Colors.white),
    bodyMedium: TextStyle(color: Colors.white),
    bodySmall: TextStyle(color: Colors.white),
  ),
  iconTheme: const IconThemeData(color: Colors.white),
);

// =====================================================
// MY APP
// =====================================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = GetStorage();

    final savedLanguage = storage.read<String>('languageCode') ?? 'en';

    const supportedLocales = [
      Locale('en'),
      Locale('fr'),
      Locale('nl'),
      Locale('es'),
      Locale('pt'),
      Locale('de'),
      Locale('ar'),
    ];

    final initialLocale = supportedLocales.firstWhere(
      (locale) => locale.languageCode == savedLanguage,
      orElse: () => const Locale('en'),
    );

    return Obx(
      () => GetMaterialApp(
        title: 'Veloria Fashion World',
        debugShowCheckedModeBanner: false,
        translations: AppTranslations(),
        locale: initialLocale,
        fallbackLocale: const Locale('en'),
        themeMode: ThemeController.to.themeMode.value,
        theme: veloriaLightTheme,
        darkTheme: veloriaDarkTheme,
        supportedLocales: supportedLocales,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const OnboardingScreen(),
      ),
    );
  }
}
