import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../l10n/app_strings.dart';
import '../state/chords.dart';
import '../state/metronome.dart';
import '../state/tuner.dart';
import '../state/tuning_fork.dart';
import 'chords_page.dart';
import 'metronome_page.dart';
import 'settings_sheet.dart';
import 'tuner_page.dart';
import 'tuning_fork_page.dart';

/// Keeps the screen on or lets it turn off.
final keepAwakeProvider = Provider<Future<void> Function(bool)>(
  (ref) => (on) => WakelockPlus.toggle(enable: on),
);

enum _Tool { tuner, chords, tuningFork, metronome }

/// The tools. Only the one on screen makes or hears sound.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  late final AppLifecycleListener _lifecycle;
  _Tool _tool = _Tool.tuner;

  /// The tuner was listening when it left the screen.
  bool _resumeTuner = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _onHide, onShow: _onShow);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(tunerProvider.notifier).startIfAllowed();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onHide() {
    if (_tool == _Tool.tuner) {
      // No microphone in the background: the user cannot see it is on.
      _leaveTuner();
    } else if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      // Phones freeze hidden apps; on a computer, the sound goes on behind
      // the other windows.
      _stopSounds();
    }
  }

  void _onShow() {
    if (_tool == _Tool.tuner) _backToTuner();
  }

  void _leaveTuner() =>
      _resumeTuner = ref.read(tunerProvider.notifier).suspend();

  void _backToTuner() {
    if (_resumeTuner) ref.read(tunerProvider.notifier).start();
    _resumeTuner = false;
  }

  void _stopSounds() {
    if (_tool == _Tool.chords) ref.read(chordsProvider.notifier).stop();
    ref.read(tuningForkProvider.notifier).stop();
    if (ref.read(metronomeProvider).playing) {
      ref.read(metronomeProvider.notifier).stop();
    }
  }

  void _select(int index) {
    final tool = _Tool.values[index];
    if (tool == _tool) return;
    _tool == _Tool.tuner ? _leaveTuner() : _stopSounds();
    setState(() => _tool = tool);
    if (tool == _Tool.tuner) _backToTuner();
  }

  void _keepAwake(bool? before, bool now) {
    // Not available everywhere: the app works without it.
    if (before != now) ref.read(keepAwakeProvider)(now).ignore();
  }

  void _onFailure(bool? before, bool now) {
    if (!now || before == true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppStrings.of(context).text.toneFailed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(
        tunerProvider.select((s) => s.status == TunerStatus.listening),
        _keepAwake,
      )
      ..listen(metronomeProvider.select((s) => s.playing), _keepAwake)
      ..listen(tunerProvider.select((s) => s.toneFailed), _onFailure)
      ..listen(chordsProvider.select((s) => s.failed), _onFailure)
      ..listen(tuningForkProvider.select((s) => s.failed), _onFailure)
      ..listen(metronomeProvider.select((s) => s.failed), _onFailure);
    final text = AppStrings.of(context).text;
    final settings = IconButton(
      key: const Key('settings'),
      icon: const Icon(Icons.settings),
      tooltip: text.settings,
      onPressed: () => showSettingsSheet(context),
    );
    final page = switch (_tool) {
      _Tool.tuner => TunerPage(settings: settings),
      _Tool.chords => ChordsPage(settings: settings),
      _Tool.tuningFork => TuningForkPage(settings: settings),
      _Tool.metronome => MetronomePage(settings: settings),
    };
    final tools = [
      (const Icon(Icons.speed, key: Key('tool-tuner')), text.tuner),
      (const Icon(Icons.grid_on, key: Key('tool-chords')), text.chords),
      (
        const Icon(Icons.music_note, key: Key('tool-tuningFork')),
        text.tuningFork
      ),
      (const Icon(Icons.timer, key: Key('tool-metronome')), text.metronome),
    ];
    // On a wide window or a phone on its side, height is what is missing.
    if (MediaQuery.sizeOf(context).width >= 600) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              child: NavigationRail(
                scrollable: true,
                labelType: NavigationRailLabelType.all,
                selectedIndex: _tool.index,
                onDestinationSelected: _select,
                destinations: [
                  for (final (icon, label) in tools)
                    NavigationRailDestination(icon: icon, label: Text(label)),
                ],
              ),
            ),
            Expanded(child: page),
          ],
        ),
      );
    }
    return Scaffold(
      body: page,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tool.index,
        onDestinationSelected: _select,
        destinations: [
          for (final (icon, label) in tools)
            NavigationDestination(icon: icon, label: label),
        ],
      ),
    );
  }
}
