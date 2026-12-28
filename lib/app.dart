import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app_info.dart';
import 'l10n/app_strings.dart';
import 'state/settings.dart';
import 'ui/tuner_page.dart';

class TemPitchApp extends ConsumerWidget {
  const TemPitchApp({super.key});

  static const _seed = Color(0xFF00696D);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: _seed),
      darkTheme: ThemeData(
        colorSchemeSeed: _seed,
        brightness: Brightness.dark,
      ),
      // Null follows the device language.
      locale: ref.watch(languageProvider),
      localeListResolutionCallback: (locales, _) => AppStrings.resolve(locales),
      localizationsDelegates: [
        AppStrings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppStrings.supportedLocales,
      home: const TunerPage(),
    );
  }
}
