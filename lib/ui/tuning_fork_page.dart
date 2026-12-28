import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../music/note.dart';
import '../state/settings.dart';
import '../state/tuning_fork.dart';
import 'a4_stepper.dart';
import 'page_body.dart';

class TuningForkPage extends ConsumerWidget {
  const TuningForkPage({super.key, required this.settings});

  /// Button of the app bar.
  final Widget settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final text = strings.text;
    final theme = Theme.of(context);
    final state = ref.watch(tuningForkProvider);
    final naming = ref.watch(noteNamingProvider);
    final a4 = ref.watch(a4Provider).toDouble();
    final controller = ref.read(tuningForkProvider.notifier);
    final note = state.note;
    final name = strings.noteName(note, naming);
    final firstOfOctave = note.midi - note.midi % 12;
    return Scaffold(
      appBar: AppBar(title: Text(text.tuningFork), actions: [settings]),
      body: PageBody(
        children: (_) => [
          Column(
            children: [
              Text.rich(
                key: const Key('fork-note'),
                TextSpan(
                  text: name,
                  children: [
                    TextSpan(
                      text: '${note.octave}',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ],
                ),
                style: theme.textTheme.displayLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                '${note.frequency(a4: a4).toStringAsFixed(1)} Hz',
                key: const Key('fork-frequency'),
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            // From low to high, as on a keyboard, in every language.
            textDirection: TextDirection.ltr,
            spacing: 8,
            runSpacing: 4,
            children: [
              for (var i = 0; i < 12; i++)
                ChoiceChip(
                  key: Key('fork-$i'),
                  showCheckmark: false,
                  // A sharp sign from another font would make the text taller
                  // than the chip, and cut.
                  label: Text(
                    strings.noteName(Note(i), naming),
                    overflow: TextOverflow.visible,
                    strutStyle: StrutStyle.fromTextStyle(
                      theme.textTheme.labelLarge!,
                      forceStrutHeight: true,
                    ),
                  ),
                  selected: note.midi % 12 == i,
                  onSelected: (_) => controller.select(Note(firstOfOctave + i)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                key: const Key('octave-lower'),
                icon: const Icon(Icons.remove),
                tooltip: text.lower,
                onPressed: note.octave > TuningForkController.minOctave
                    ? () => controller.select(Note(note.midi - 12))
                    : null,
              ),
              Flexible(child: Text('${text.octave} ${note.octave}')),
              IconButton(
                key: const Key('octave-higher'),
                icon: const Icon(Icons.add),
                tooltip: text.higher,
                onPressed: note.octave < TuningForkController.maxOctave
                    ? () => controller.select(Note(note.midi + 12))
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          const A4Stepper(),
          const SizedBox(height: 16),
          PlayButton(
            key: const Key('fork-play'),
            playing: state.playing,
            playLabel: text.play,
            stopLabel: text.stop,
            onPressed: controller.toggle,
          ),
        ],
      ),
    );
  }
}
