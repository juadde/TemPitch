import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../music/instruments.dart';
import '../state/settings.dart';

/// The instrument and its tuning, and the way to change them.
class InstrumentButton extends StatelessWidget {
  const InstrumentButton({
    super.key,
    required this.instrument,
    required this.tuning,
    this.choices = instruments,
  });

  final Instrument instrument;
  final Tuning? tuning;

  /// The instruments to choose from.
  final List<Instrument> choices;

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
        onTap: () => showInstrumentSheet(context, choices),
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

Future<void> showInstrumentSheet(
  BuildContext context,
  List<Instrument> choices,
) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _InstrumentSheet(choices),
    );

/// Instruments, each with its tunings once chosen.
class _InstrumentSheet extends ConsumerWidget {
  const _InstrumentSheet(this.choices);

  final List<Instrument> choices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final naming = ref.watch(noteNamingProvider);
    final selection = ref.watch(selectionProvider);
    final controller = ref.read(selectionProvider.notifier);
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          for (final instrument in choices) ...[
            ListTile(
              key: Key('instrument-${instrument.id.name}'),
              title: Text(strings.instrumentName(instrument.id)),
              selected: instrument.id == selection.instrument.id,
              trailing: instrument.id == selection.instrument.id
                  ? const Icon(Icons.check)
                  : null,
              onTap: () {
                controller.setInstrument(instrument);
                // Stay open when there is a tuning to choose.
                if (instrument.tunings.length < 2) Navigator.pop(context);
              },
            ),
            if (instrument.id == selection.instrument.id &&
                instrument.tunings.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: RadioGroup<TuningId>(
                  groupValue: selection.tuning?.id,
                  onChanged: (id) {
                    controller.setTuning(instrument.tuning(id)!);
                    Navigator.pop(context);
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(strings.text.tuning, style: theme.textTheme.labelLarge),
                      for (final tuning in instrument.tunings)
                        RadioListTile<TuningId>(
                          key: Key('tuning-${tuning.id.name}'),
                          value: tuning.id,
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(strings.tuningName(tuning.id)),
                          subtitle: Text(
                            tuning.strings
                                .map((note) => strings.noteName(note, naming))
                                .join(' '),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
