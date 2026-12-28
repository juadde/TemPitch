import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../music/chords.dart';
import '../state/chords.dart';
import '../state/settings.dart';
import 'chord_diagram.dart';
import 'instrument_sheet.dart';
import 'page_body.dart';

class ChordsPage extends ConsumerStatefulWidget {
  const ChordsPage({super.key, required this.settings});

  /// Button of the app bar.
  final Widget settings;

  @override
  ConsumerState<ChordsPage> createState() => _ChordsPageState();
}

class _ChordsPageState extends ConsumerState<ChordsPage> {
  bool _favorites = false;

  @override
  Widget build(BuildContext context) {
    final text = AppStrings.of(context).text;
    final (:instrument, :tuning) = ref.watch(chordInstrumentProvider);
    return Scaffold(
      appBar: AppBar(
        title: InstrumentButton(
          instrument: instrument,
          tuning: tuning,
          choices: chordInstruments,
        ),
        titleSpacing: 8,
        actions: [
          IconButton(
            key: const Key('favorites'),
            isSelected: _favorites,
            icon: const Icon(Icons.star_border),
            selectedIcon: const Icon(Icons.star),
            tooltip: text.favorites,
            onPressed: () => setState(() => _favorites = !_favorites),
          ),
          widget.settings,
        ],
      ),
      body: _favorites
          ? _Favorites(onOpen: () => setState(() => _favorites = false))
          : const _Library(),
    );
  }
}

/// One chord, and the way to choose another.
class _Library extends ConsumerWidget {
  const _Library();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final text = strings.text;
    final naming = ref.watch(noteNamingProvider);
    final state = ref.watch(chordsProvider);
    final chord = state.chord;
    final controller = ref.read(chordsProvider.notifier);
    return PageBody(
      children: (height) => [
        _ChordView(diagramWidth: (height * 0.36).clamp(140, 240)),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('chord-play'),
          icon: const Icon(Icons.play_arrow),
          label: Text(text.play),
          onPressed: controller.play,
        ),
        const SizedBox(height: 16),
        _Choices(
          children: [
            for (var root = 0; root < 12; root++)
              _choice(
                context,
                key: Key('root-$root'),
                label: strings.chordName(Chord(root, ChordType.major), naming),
                selected: chord.root == root,
                onSelected: () => controller.select(Chord(root, chord.type)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(),
        const SizedBox(height: 8),
        // The names of the chords themselves: nothing to learn or translate.
        _Choices(
          children: [
            for (final type in ChordType.values)
              _choice(
                context,
                key: Key('type-${type.name}'),
                label: strings.chordName(Chord(chord.root, type), naming),
                selected: chord.type == type,
                onSelected: () => controller.select(Chord(chord.root, type)),
              ),
          ],
        ),
      ],
    );
  }

  static Widget _choice(
    BuildContext context, {
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) =>
      ChoiceChip(
        key: key,
        showCheckmark: false,
        // As for the tuning fork: an accidental from another font would be
        // cut.
        label: Text(
          label,
          textDirection: TextDirection.ltr,
          overflow: TextOverflow.visible,
          strutStyle: StrutStyle.fromTextStyle(
            Theme.of(context).textTheme.labelLarge!,
            forceStrutHeight: true,
          ),
        ),
        selected: selected,
        onSelected: (_) => onSelected(),
      );
}

class _Choices extends StatelessWidget {
  const _Choices({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        textDirection: TextDirection.ltr,
        spacing: 8,
        runSpacing: 4,
        children: children,
      );
}

/// Name, notes and diagram of the chord, with its other positions.
class _ChordView extends ConsumerWidget {
  const _ChordView({required this.diagramWidth});

  final double diagramWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final text = strings.text;
    final theme = Theme.of(context);
    final naming = ref.watch(noteNamingProvider);
    final ChordsState(:chord, :position) = ref.watch(chordsProvider);
    final tuning = ref.watch(chordInstrumentProvider).tuning;
    final voicings = ref.watch(voicingsProvider(chord));
    final controller = ref.read(chordsProvider.notifier);
    final favorite = ref.watch(
      favoriteChordsProvider.select((chords) => chords.contains(chord)),
    );
    final several = voicings.length > 1;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // As wide as the button, to center the name.
            const SizedBox(width: 48),
            Flexible(
              child: FittedBox(
                child: Text(
                  strings.chordName(chord, naming),
                  key: const Key('chord-name'),
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            IconButton(
              key: const Key('favorite'),
              isSelected: favorite,
              icon: const Icon(Icons.star_border),
              selectedIcon: const Icon(Icons.star),
              tooltip: favorite ? text.removeFavorite : text.addFavorite,
              onPressed: () =>
                  ref.read(favoriteChordsProvider.notifier).toggle(chord),
            ),
          ],
        ),
        Text(
          strings.chordNotes(chord, naming).join(' · '),
          key: const Key('chord-notes'),
          textDirection: TextDirection.ltr,
          style: theme.textTheme.bodyLarge
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          // The neck goes the same way in every language.
          textDirection: TextDirection.ltr,
          children: [
            IconButton(
              key: const Key('position-previous'),
              icon: const Icon(Icons.chevron_left, textDirection: TextDirection.ltr),
              tooltip: text.previousPosition,
              onPressed: several ? () => controller.move(-1) : null,
            ),
            ChordDiagram(
              key: const Key('chord-diagram'),
              voicing: voicings[position],
              width: diagramWidth,
              stringNames: [
                for (final note in tuning.strings)
                  strings.noteName(note, naming),
              ],
            ),
            IconButton(
              key: const Key('position-next'),
              icon: const Icon(Icons.chevron_right, textDirection: TextDirection.ltr),
              tooltip: text.nextPosition,
              onPressed: several ? () => controller.move(1) : null,
            ),
          ],
        ),
        Text(
          '${position + 1} / ${voicings.length}',
          key: const Key('position'),
          textDirection: TextDirection.ltr,
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// All the favorites at a glance, as on a song sheet.
class _Favorites extends ConsumerWidget {
  const _Favorites({required this.onOpen});

  /// A chord was chosen: show it.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final naming = ref.watch(noteNamingProvider);
    final chords = ref.watch(favoriteChordsProvider);
    if (chords.isEmpty) {
      return PageBody(
        children: (_) => [
          Column(
            children: [
              Icon(Icons.star_border,
                  size: 48, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: 16),
              Text(
                strings.text.noFavorite,
                key: const Key('no-favorite'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ],
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final chord in chords)
                Card.outlined(
                  key: Key('favorite-${chord.id}'),
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      ref.read(chordsProvider.notifier).select(chord);
                      onOpen();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: SizedBox(
                        width: 112,
                        child: Column(
                          children: [
                            FittedBox(
                              child: Text(
                                strings.chordName(chord, naming),
                                textDirection: TextDirection.ltr,
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            ChordDiagram(
                              voicing: ref.watch(voicingsProvider(chord)).first,
                              width: 112,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
