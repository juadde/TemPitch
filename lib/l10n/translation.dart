import '../music/instruments.dart';
import '../music/note.dart';

/// Every text of the app in one language. All are required: the app does not
/// compile when a language misses one.
class Translation {
  const Translation({
    required this.languageName,
    required this.naming,
    this.solfege = 'Do Re Mi Fa Sol La Si',
    required this.start,
    required this.stop,
    required this.playString,
    required this.playNote,
    required this.microphoneUse,
    required this.inTune,
    required this.tooLow,
    required this.tooHigh,
    required this.allTuned,
    required this.auto,
    required this.autoHint,
    required this.referenceTone,
    required this.stopTone,
    required this.toneFailed,
    required this.microphoneDenied,
    required this.microphoneUnavailable,
    required this.instrument,
    required this.tuning,
    required this.settings,
    required this.language,
    required this.deviceLanguage,
    required this.noteNames,
    required this.byLanguage,
    required this.referencePitch,
    required this.needleSpeed,
    required this.slow,
    required this.fast,
    required this.lower,
    required this.higher,
    required this.version,
    required this.license,
    required this.tuner,
    required this.tuningFork,
    required this.metronome,
    required this.play,
    required this.octave,
    required this.beatsPerBar,
    required this.clicksPerBeat,
    required this.accentFirst,
    required this.tapTempo,
    required this.chords,
    required this.favorites,
    required this.noFavorite,
    required this.addFavorite,
    required this.removeFavorite,
    required this.previousPosition,
    required this.nextPosition,
    required this.instruments,
    required this.tunings,
  });

  /// The language in itself, so it can be found whatever the current one.
  final String languageName;

  /// How musicians usually write notes in this language.
  final NoteNaming naming;

  /// The seven syllables, separated by spaces.
  final String solfege;

  final String start;
  final String stop;
  final String playString;
  final String playNote;
  final String microphoneUse;
  final String inTune;
  final String tooLow;
  final String tooHigh;
  final String allTuned;
  final String auto;
  final String autoHint;
  final String referenceTone;
  final String stopTone;
  final String toneFailed;
  final String microphoneDenied;
  final String microphoneUnavailable;
  final String instrument;
  final String tuning;
  final String settings;
  final String language;
  final String deviceLanguage;
  final String noteNames;
  final String byLanguage;
  final String referencePitch;
  final String needleSpeed;
  final String slow;
  final String fast;
  final String lower;
  final String higher;

  /// Before the version number, with the colon as the language writes it.
  final String version;
  final String license;
  final String tuner;
  final String tuningFork;
  final String metronome;
  final String play;
  final String octave;
  final String beatsPerBar;
  final String clicksPerBeat;
  final String accentFirst;
  final String tapTempo;
  final String chords;
  final String favorites;
  final String noFavorite;
  final String addFavorite;
  final String removeFavorite;
  final String previousPosition;
  final String nextPosition;
  final Map<InstrumentId, String> instruments;

  /// Only the tunings with a name to translate: guitarists say "Drop D" or
  /// "Open G" everywhere (see AppStrings.tuningName).
  final Map<TuningId, String> tunings;
}
