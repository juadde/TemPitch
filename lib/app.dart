import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app_info.dart';
import 'l10n/app_strings.dart';
import 'state/settings.dart';
import 'ui/home_page.dart';

class TemPitchApp extends ConsumerWidget {
  const TemPitchApp({super.key, this.fontFamilyFallback});

  /// Fonts for the signs missing from the main one, such as ♯. Devices choose
  /// their own; the images of the store need one.
  final List<String>? fontFamilyFallback;

  static const _seed = Color(0xFF00696D);

  /// The same on every device: iOS would center the choice of the instrument.
  static const _appBar = AppBarThemeData(centerTitle: false);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: _seed,
        appBarTheme: _appBar,
        fontFamilyFallback: fontFamilyFallback,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: _seed,
        appBarTheme: _appBar,
        brightness: Brightness.dark,
        fontFamilyFallback: fontFamilyFallback,
      ),
      // Null follows the device language.
      locale: ref.watch(languageProvider),
      localeListResolutionCallback: (locales, _) => AppStrings.resolve(locales),
      localizationsDelegates: [
        AppStrings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppStrings.supportedLocales,
      home: const HomePage(),
    );
  }
}
