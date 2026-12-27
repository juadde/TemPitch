import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../state/settings.dart';

/// Pitch of A4, one hertz at a time.
class A4Stepper extends ConsumerWidget {
  const A4Stepper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppStrings.of(context).text;
    final a4 = ref.watch(a4Provider);
    final set = ref.read(a4Provider.notifier).set;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text.referencePitch, textAlign: TextAlign.center),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // As wide as the reset button, to keep the value in the middle.
            SizedBox(
              width: 48 + Theme.of(context).visualDensity.baseSizeAdjustment.dx,
            ),
            IconButton(
              key: const Key('a4-lower'),
              icon: const Icon(Icons.remove),
              tooltip: text.lower,
              onPressed: a4 > A4Controller.min ? () => set(a4 - 1) : null,
            ),
            Flexible(child: Text('$a4 Hz', key: const Key('a4'))),
            IconButton(
              key: const Key('a4-higher'),
              icon: const Icon(Icons.add),
              tooltip: text.higher,
              onPressed: a4 < A4Controller.max ? () => set(a4 + 1) : null,
            ),
            IconButton(
              key: const Key('a4-reset'),
              icon: const Icon(Icons.restart_alt),
              tooltip: '${A4Controller.standard} Hz',
              onPressed: a4 == A4Controller.standard
                  ? null
                  : () => set(A4Controller.standard),
            ),
          ],
        ),
      ],
    );
  }
}
