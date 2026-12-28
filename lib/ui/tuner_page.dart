import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../audio/microphone.dart';
import '../l10n/app_strings.dart';
import '../music/instruments.dart';
import '../music/note.dart';
import '../state/settings.dart';
import '../state/tuner.dart';
import 'gauge.dart';
import 'instrument_sheet.dart';
import 'settings_sheet.dart';

/// Keeps the screen on or lets it turn off.
final keepAwakeProvider = Provider<Future<void> Function(bool)>(
  (ref) => (on) => WakelockPlus.toggle(enable: on),
);

class TunerPage extends ConsumerStatefulWidget {
  const TunerPage({super.key});

  @override
  ConsumerState<TunerPage> createState() => _TunerPageState();
}

class _TunerPageState extends ConsumerState<TunerPage> {
  late final AppLifecycleListener _lifecycle;
  bool _resume = false;

  TunerController get _tuner => ref.read(tunerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      // No microphone in the background: the user cannot see it is on.
      onHide: () => _resume = _tuner.suspend(),
      onShow: () {
        if (_resume) _tuner.start();
        _resume = false;
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tuner.startIfAllowed();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onTunerChanged(TunerState? before, TunerState now) {
    final listening = now.status == TunerStatus.listening;
    if ((before?.status == TunerStatus.listening) != listening) {
      // Not available everywhere: the tuner works without it.
      ref.read(keepAwakeProvider)(listening).ignore();
    }
    if (now.tuned.length > (before?.tuned.length ?? 0)) {
      HapticFeedback.mediumImpact().ignore();
    }
    if (now.toneFailed && before?.toneFailed != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).text.toneFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tunerProvider, _onTunerChanged);
    final strings = AppStrings.of(context);
    final text = strings.text;
    final (:instrument, :tuning) = ref.watch(selectionProvider);
    return Scaffold(
      appBar: AppBar(
        title: _InstrumentButton(instrument: instrument, tuning: tuning),
        titleSpacing: 8,
        actions: [
          IconButton(
            key: const Key('settings'),
            icon: const Icon(Icons.tune),
            tooltip: text.settings,
            onPressed: () => showSettingsSheet(context),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 560,
                  minHeight: box.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _Display(
                        gaugeHeight: (box.maxHeight * 0.32).clamp(110, 260),
                      ),
                      if (tuning != null) ...[
                        const SizedBox(height: 16),
                        _Strings(notes: tuning.strings),
                      ],
                      const SizedBox(height: 16),
                      const _Controls(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The instrument and its tuning, and the way to change them.
class _InstrumentButton extends StatelessWidget {
  const _InstrumentButton({required this.instrument, required this.tuning});

  final Instrument instrument;
  final Tuning? tuning;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final text = strings.text;
    final theme = Theme.of(context);
    final tuning = this.tuning;
    return Tooltip(
      message: text.instrument,
      child: InkWell(
        key: const Key('instrument'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => showInstrumentSheet(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.instrumentName(instrument.id),
                      style: theme.textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (tuning != null)
                      Text(
                        strings.tuningName(tuning.id),
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dial, note and advice.
class _Display extends ConsumerWidget {
  const _Display({required this.gaugeHeight});

  final double gaugeHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final text = strings.text;
    final theme = Theme.of(context);
    final state = ref.watch(tunerProvider);
    final naming = ref.watch(noteNamingProvider);
    final tuning = ref.watch(selectionProvider).tuning;
    final selected = state.selectedString;
    final reading = state.reading;
    final note = state.playing ??
        reading?.target ??
        (tuning != null && selected != null ? tuning.strings[selected] : null);
    final name = note == null ? null : strings.noteName(note, naming);
    final good = inTuneColor(theme.brightness);

    final (String advice, IconData? icon) = switch (state) {
      TunerState(playing: _?) => (text.referenceTone, Icons.volume_up),
      TunerState(problem: MicrophoneProblem.permissionDenied) => (
          text.microphoneDenied,
          Icons.mic_off
        ),
      TunerState(problem: MicrophoneProblem.unavailable) => (
          // The recorder of the Linux build calls the PulseAudio tools.
          defaultTargetPlatform == TargetPlatform.linux && !kIsWeb
              ? '${text.microphoneUnavailable} (pulseaudio-utils)'
              : text.microphoneUnavailable,
          Icons.mic_off
        ),
      TunerState(status: TunerStatus.stopped) => (text.microphoneUse, null),
      TunerState(reading: final r?) when r.inTune => (
          text.inTune,
          Icons.check_circle
        ),
      TunerState(reading: final r?) when r.cents < 0 => (
          text.tooLow,
          Icons.arrow_upward
        ),
      TunerState(reading: _?) => (text.tooHigh, Icons.arrow_downward),
      _
          when tuning != null &&
              state.tuned.length == tuning.strings.length =>
        (text.allTuned, Icons.check_circle),
      _ => (tuning == null ? text.playNote : text.playString, null),
    };
    final inTune = reading?.inTune ?? false;

    return Column(
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: gaugeHeight,
            child: TunerGauge(cents: reading?.cents),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: note == null ? null : '$name ${note.octave}',
          excludeSemantics: true,
          child: _NoteName(
            key: const Key('note'),
            name: name,
            octave: note?.octave,
            color: inTune ? good : theme.colorScheme.onSurface,
          ),
        ),
        SizedBox(
          height: 24,
          child: Text(
            reading == null ? '' : _measure(reading),
            textDirection: TextDirection.ltr,
            key: const Key('measure'),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          // The buttons below stay in place when the text changes.
          constraints: const BoxConstraints(minHeight: 72),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: inTune ? good : null),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    advice,
                    key: const Key('advice'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(color: inTune ? good : null),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _measure(Reading reading) {
    final cents = reading.cents.round();
    final sign = cents > 0 ? '+' : (cents < 0 ? '−' : '');
    return '$sign${cents.abs()} cents · '
        '${reading.frequency.toStringAsFixed(1)} Hz';
  }
}

class _NoteName extends StatelessWidget {
  const _NoteName({
    super.key,
    required this.name,
    required this.octave,
    required this.color,
  });

  final String? name;
  final int? octave;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Text.rich(
      TextSpan(
        text: name ?? '–',
        children: [
          if (octave != null)
            TextSpan(
              text: '$octave',
              style: theme.headlineSmall?.copyWith(color: color),
            ),
        ],
      ),
      style: theme.displayLarge?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// The strings, to choose one by hand and see which are done.
class _Strings extends ConsumerWidget {
  const _Strings({required this.notes});

  final List<Note> notes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final text = strings.text;
    final state = ref.watch(tunerProvider);
    final naming = ref.watch(noteNamingProvider);
    final controller = ref.read(tunerProvider.notifier);
    final current = state.selectedString ?? state.reading?.string;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          // The order of the strings on the instrument, in every language.
          textDirection: TextDirection.ltr,
          children: [
            for (final (i, note) in notes.indexed)
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _StringButton(
                    key: Key('string-$i'),
                    label: strings.noteName(note, naming),
                    octave: note.octave,
                    current: i == current,
                    tuned: state.tuned.contains(i),
                    tunedLabel: text.inTune,
                    onTap: () => controller.selectString(
                      // A second tap goes back to automatic.
                      state.selectedString == i && state.playing == null
                          ? null
                          : i,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Tooltip(
          message: text.autoHint,
          child: FilterChip(
            key: const Key('auto'),
            label: Text(text.auto),
            selected: state.selectedString == null,
            onSelected: state.playing != null
                ? null
                : (_) => controller.selectString(null),
          ),
        ),
      ],
    );
  }
}

class _StringButton extends StatelessWidget {
  const _StringButton({
    super.key,
    required this.label,
    required this.octave,
    required this.current,
    required this.tuned,
    required this.tunedLabel,
    required this.onTap,
  });

  final String label;
  final int octave;
  final bool current;
  final bool tuned;
  final String tunedLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final good = inTuneColor(theme.brightness);
    final foreground =
        current ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: current,
      label: '$label $octave${tuned ? ', $tunedLabel' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: current ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: tuned ? good : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 64,
            height: 68,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      label,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(color: foreground),
                    ),
                  ),
                ),
                SizedBox(
                  height: 18,
                  child: tuned
                      ? Icon(Icons.check, size: 18, color: good)
                      : Text(
                          '$octave',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: foreground),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Microphone and reference note.
class _Controls extends ConsumerWidget {
  const _Controls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final text = strings.text;
    final (:status, :playing) = ref.watch(
      tunerProvider.select((s) => (status: s.status, playing: s.playing)),
    );
    final controller = ref.read(tunerProvider.notifier);
    final stopped = status == TunerStatus.stopped;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        if (stopped)
          FilledButton.icon(
            key: const Key('start'),
            icon: const Icon(Icons.mic),
            label: Text(text.start),
            onPressed: controller.start,
          )
        else
          FilledButton.tonalIcon(
            key: const Key('stop'),
            icon: const Icon(Icons.stop),
            label: Text(text.stop),
            onPressed: controller.stop,
          ),
        OutlinedButton.icon(
          key: const Key('tone'),
          icon: Icon(playing == null ? Icons.volume_up : Icons.volume_off),
          label: Text(
            playing == null ? text.referenceTone : text.stopTone,
          ),
          onPressed: controller.toggleTone,
        ),
      ],
    );
  }
}
