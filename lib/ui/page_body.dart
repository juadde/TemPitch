import 'package:material_ui/material_ui.dart';

/// Spreads [children] over the height of the screen, and scrolls when they
/// do not fit (phone on its side, large text, bars of a browser).
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.footer});

  final List<Widget> Function(double height) children;

  /// See [PageFrame].
  final Widget? footer;

  @override
  Widget build(BuildContext context) => PageFrame(
        footer: footer,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 560,
                  minHeight: box.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: children(box.maxHeight),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Keeps the main buttons of a page in sight, below what may scroll.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.child, required this.footer});

  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(
          children: [
            Expanded(child: child),
            if (footer case final footer?)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: footer,
              ),
          ],
        ),
      );
}

/// Main button of a page: starts and stops the sound.
class PlayButton extends StatelessWidget {
  const PlayButton({
    super.key,
    required this.playing,
    required this.playLabel,
    required this.stopLabel,
    required this.onPressed,
  });

  final bool playing;
  final String playLabel;
  final String stopLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => playing
      ? FilledButton.tonalIcon(
          icon: const Icon(Icons.stop),
          label: Text(stopLabel),
          onPressed: onPressed,
        )
      : FilledButton.icon(
          icon: const Icon(Icons.play_arrow),
          label: Text(playLabel),
          onPressed: onPressed,
        );
}
