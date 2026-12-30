import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/pitch_smoother.dart';
import '../l10n/app_strings.dart';
import '../music/instruments.dart';
import '../music/note.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('overridden in main()'),
);

/// Language chosen in the app: null follows the device (English when the
/// device language has no translation).
final languageProvider =
    NotifierProvider<LanguageController, Locale?>(LanguageController.new);

class LanguageController extends Notifier<Locale?> {
  static const _key = 'language';

  @override
  Locale? build() {
    final tag = ref.watch(sharedPreferencesProvider).getString(_key);
    return AppStrings.translations.containsKey(tag)
        ? AppStrings.localeOf(tag!)
        : null;
  }

  void set(Locale? locale) {
    state = locale;
    _write(ref, _key, locale == null ? null : AppStrings.tagFor(locale));
  }
}

/// How notes are written: null follows the habit of the language.
final noteNamingProvider =
    NotifierProvider<NoteNamingController, NoteNaming?>(
        NoteNamingController.new);

class NoteNamingController extends Notifier<NoteNaming?> {
  static const _key = 'note_naming';

  @override
  NoteNaming? build() {
    final name = ref.watch(sharedPreferencesProvider).getString(_key);
    return NoteNaming.values.where((n) => n.name == name).firstOrNull;
  }

  void set(NoteNaming? naming) {
    state = naming;
    _write(ref, _key, naming?.name);
  }
}

/// How fast the needle of the tuner follows the sound.
final needleSpeedProvider =
    NotifierProvider<NeedleSpeedController, NeedleSpeed>(
        NeedleSpeedController.new);

class NeedleSpeedController extends Notifier<NeedleSpeed> {
  static const _key = 'needle_speed';

  @override
  NeedleSpeed build() {
    final step = switch (ref.watch(sharedPreferencesProvider).get(_key)) {
      final int step => step.clamp(0, NeedleSpeed.max),
      // Saved by the versions with three speeds.
      'slow' => 1,
      'fast' => 8,
      _ => NeedleSpeed.standard.step,
    };
    return NeedleSpeed(step);
  }

  void set(NeedleSpeed speed) {
    state = speed;
    ref.read(sharedPreferencesProvider).setInt(_key, speed.step);
  }
}

/// Frequency of A4, in Hz: 440 almost everywhere, 442 in many orchestras,
/// 415 for baroque music.
final a4Provider = NotifierProvider<A4Controller, int>(A4Controller.new);

class A4Controller extends Notifier<int> {
  static const _key = 'a4';
  static const min = 415;
  static const max = 466;
  static const standard = 440;

  @override
  int build() =>
      (ref.watch(sharedPreferencesProvider).getInt(_key) ?? standard)
          .clamp(min, max);

  void set(int frequency) {
    state = frequency.clamp(min, max);
    ref.read(sharedPreferencesProvider).setInt(_key, state);
  }
}

/// The instrument to tune and its tuning (null for the chromatic tuner).
typedef Selection = ({Instrument instrument, Tuning? tuning});

final selectionProvider =
    NotifierProvider<SelectionController, Selection>(SelectionController.new);

class SelectionController extends Notifier<Selection> {
  static const _key = 'instrument';

  /// Each instrument remembers its own tuning.
  static String _tuningKey(Instrument instrument) =>
      'tuning_${instrument.id.name}';

  @override
  Selection build() => _load(
        Instrument.byName(ref.watch(sharedPreferencesProvider).getString(_key)),
      );

  Selection _load(Instrument instrument) {
    final name =
        ref.read(sharedPreferencesProvider).getString(_tuningKey(instrument));
    final id = TuningId.values.where((t) => t.name == name).firstOrNull;
    return (instrument: instrument, tuning: instrument.tuning(id));
  }

  void setInstrument(Instrument instrument) {
    state = _load(instrument);
    _write(ref, _key, instrument.id.name);
  }

  void setTuning(Tuning tuning) {
    final instrument = state.instrument;
    state = (instrument: instrument, tuning: tuning);
    _write(ref, _tuningKey(instrument), tuning.id.name);
  }
}

void _write(Ref ref, String key, String? value) {
  final prefs = ref.read(sharedPreferencesProvider);
  if (value == null) {
    prefs.remove(key);
  } else {
    prefs.setString(key, value);
  }
}
