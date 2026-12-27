import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/metronome.dart';
import '../l10n/app_strings.dart';
import '../state/metronome.dart';
import 'page_body.dart';

/// Time since the app started, to measure the taps.
final tapClockProvider = Provider<Duration Function()>((ref) {
  final watch = Stopwatch()..start();
  return () => watch.elapsed;
});

class MetronomePage extends ConsumerWidget {
  const MetronomePage({super.key, required this.settings});

  /// Button of the app bar.
  final Widget settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppStrings.of(context).text;
    final theme = Theme.of(context);
    final MetronomeState(:beat, :playing) = ref.watch(metronomeProvider);
    final controller = ref.read(metronomeProvider.notifier);
    void setTempo(int tempo) => controller.set(beat.copyWith(tempo: tempo));
    return Scaffold(
      appBar: AppBar(title: Text(text.metronome), actions: [settings]),
      body: PageBody(
        children: (_) => [
          _Beats(beat: beat, playing: playing),
          const SizedBox(height: 16),
          Column(
            children: [
              Text(
                '${beat.tempo}',
                key: const Key('tempo'),
                style: theme.textTheme.displayLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                'BPM · ${beat.marking}',
                key: const Key('marking'),
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              Row(
                children: [
                  IconButton(
                    key: const Key('tempo-lower'),
                    icon: const Icon(Icons.remove),
                    tooltip: text.lower,
                    onPressed: beat.tempo > Beat.minTempo
                        ? () => setTempo(beat.tempo - 1)
                        : null,
                  ),
                  Expanded(
                    child: Slider(
                      key: const Key('tempo-slider'),
                      min: Beat.minTempo.toDouble(),
                      max: Beat.maxTempo.toDouble(),
                      value: beat.tempo.toDouble(),
                      semanticFormatterCallback: (v) => '${v.round()} BPM',
                      onChanged: (v) => setTempo(v.round()),
                    ),
                  ),
                  IconButton(
                    key: const Key('tempo-higher'),
                    icon: const Icon(Icons.add),
                    tooltip: text.higher,
                    onPressed: beat.tempo < Beat.maxTempo
                        ? () => setTempo(beat.tempo + 1)
                        : null,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Column(
            children: [
              _Stepper(
                name: 'beats',
                label: text.beatsPerBar,
                value: beat.beats,
                max: Beat.maxBeats,
                onChanged: (v) => controller.set(beat.copyWith(beats: v)),
              ),
              _Stepper(
                name: 'clicks',
                label: text.clicksPerBeat,
                value: beat.clicks,
                max: Beat.maxClicks,
                onChanged: (v) => controller.set(beat.copyWith(clicks: v)),
              ),
              SwitchListTile(
                key: const Key('accent'),
                contentPadding: EdgeInsets.zero,
                title: Text(text.accentFirst),
                value: beat.accent,
                onChanged: (v) => controller.set(beat.copyWith(accent: v)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              PlayButton(
                key: const Key('metronome-play'),
                playing: playing,
                playLabel: text.play,
                stopLabel: text.stop,
                onPressed: controller.toggle,
              ),
              OutlinedButton.icon(
                key: const Key('tap'),
                icon: const Icon(Icons.touch_app),
                label: Text(text.tapTempo),
                onPressed: () => controller.tap(ref.read(tapClockProvider)()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.name,
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String name;
  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context).text;
    return Row(
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ),
        IconButton(
          key: Key('$name-lower'),
          icon: const Icon(Icons.remove),
          tooltip: text.lower,
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 32,
          child: Text(
            '$value',
            key: Key(name),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          key: Key('$name-higher'),
          icon: const Icon(Icons.add),
          tooltip: text.higher,
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

/// One dot per beat, lit while it is heard: it follows the sound, not a
/// timer.
class _Beats extends ConsumerStatefulWidget {
  const _Beats({required this.beat, required this.playing});

  final Beat beat;
  final bool playing;

  @override
  ConsumerState<_Beats> createState() => _BeatsState();
}

class _BeatsState extends ConsumerState<_Beats>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) {
    final now = ref.read(metronomeProvider.notifier).currentBeat;
    if (now != _current) setState(() => _current = now);
  });
  int? _current;

  @override
  void initState() {
    super.initState();
    if (widget.playing) _ticker.start();
  }

  @override
  void didUpdateWidget(_Beats old) {
    super.didUpdateWidget(old);
    if (widget.playing && !_ticker.isActive) _ticker.start();
    if (!widget.playing && _ticker.isActive) {
      _ticker.stop();
      _current = null;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        textDirection: TextDirection.ltr,
        spacing: 12,
        runSpacing: 12,
        children: [
          for (var i = 0; i < widget.beat.beats; i++)
            Container(
              key: Key('beat-$i${i == _current ? '-on' : ''}'),
              width: i == 0 && widget.beat.accent ? 32 : 24,
              height: i == 0 && widget.beat.accent ? 32 : 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == _current
                    ? scheme.primary
                    : scheme.surfaceContainerHighest,
                border: Border.all(color: scheme.outline),
              ),
            ),
        ],
      ),
    );
  }
}
