import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../l10n/app_strings.dart';
import '../music/note.dart';
import '../state/settings.dart';

Future<void> showSettingsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => const _SettingsSheet(),
    );

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  static Map<NoteNaming, String> _namings(String solfege) => {
    NoteNaming.english: 'C D E F G A B',
    NoteNaming.solfege: solfege,
    NoteNaming.german: 'C D E F G A H',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context).text;
    final language = ref.watch(languageProvider);
    final a4 = ref.watch(a4Provider);
    final setA4 = ref.read(a4Provider.notifier).set;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.settings, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Text(strings.referencePitch),
          Row(
            children: [
              IconButton(
                key: const Key('a4-lower'),
                icon: const Icon(Icons.remove),
                tooltip: strings.lower,
                onPressed:
                    a4 > A4Controller.min ? () => setA4(a4 - 1) : null,
              ),
              Text('$a4 Hz', key: const Key('a4')),
              IconButton(
                key: const Key('a4-higher'),
                icon: const Icon(Icons.add),
                tooltip: strings.higher,
                onPressed:
                    a4 < A4Controller.max ? () => setA4(a4 + 1) : null,
              ),
              const Spacer(),
              IconButton(
                key: const Key('a4-reset'),
                icon: const Icon(Icons.restart_alt),
                tooltip: '${A4Controller.standard} Hz',
                onPressed: a4 == A4Controller.standard
                    ? null
                    : () => setA4(A4Controller.standard),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Choice<NoteNaming?>(
            key: const Key('naming'),
            label: strings.noteNames,
            value: ref.watch(noteNamingProvider),
            options: {null: strings.byLanguage, ..._namings(strings.solfege)},
            onChanged: ref.read(noteNamingProvider.notifier).set,
          ),
          const SizedBox(height: 16),
          _Choice<String?>(
            key: const Key('language'),
            label: strings.language,
            value: language == null ? null : AppStrings.tagFor(language),
            options: {
              null: strings.deviceLanguage,
              for (final MapEntry(:key, :value)
                  in AppStrings.translations.entries)
                key: value.languageName,
            },
            onChanged: (tag) => ref
                .read(languageProvider.notifier)
                .set(tag == null ? null : AppStrings.localeOf(tag)),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline),
            title: Text(
              MaterialLocalizations.of(context).aboutListTileTitle(appName),
            ),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: appName,
              children: [
                Text(strings.license),
                const SizedBox(height: 8),
                const SelectableText(sourceUrl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            isDense: true,
            items: [
              for (final MapEntry(:key, :value) in options.entries)
                DropdownMenuItem(value: key, child: Text(value)),
            ],
            onChanged: (value) => onChanged(value as T),
          ),
        ),
      );
}
