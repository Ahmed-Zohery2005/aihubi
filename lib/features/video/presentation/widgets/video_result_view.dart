import 'dart:io';

import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/video/video_provider.dart';
import 'package:aihubi/core/ai/presentation/ai_copy.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Shows a finished video: an inline player on mobile, and an "open"
/// action on Linux where the video plugin has no implementation.
class VideoResultView extends StatelessWidget {
  const VideoResultView({
    super.key,
    required this.output,
    required this.aspectRatio,
  });

  final VideoOutput output;
  final VideoAspectRatio aspectRatio;

  @override
  Widget build(BuildContext context) {
    return switch (output) {
      VideoFile(:final path) when Platform.isLinux => _OpenExternally(
        path: path,
      ),
      VideoFile(:final path) => _InlinePlayer(
        path: path,
        aspectRatio: aspectRatio,
      ),
      VideoPlaceholder() => _Frame(
        aspectRatio: aspectRatio,
        child: const _FrameMessage(
          icon: AppIcons.filmSlate,
          text: 'Mock render finished. Pick a real model to get a file.',
        ),
      ),
    };
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.aspectRatio, required this.child});

  final VideoAspectRatio aspectRatio;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxHeight: Sizes.videoPreviewMaxHeight,
      ),
      child: AspectRatio(
        aspectRatio: aspectRatio.value,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.background,
            borderRadius: Radii.smAll,
            border: Border.all(color: palette.border),
          ),
          child: ClipRRect(borderRadius: Radii.smAll, child: child),
        ),
      ),
    );
  }
}

class _FrameMessage extends StatelessWidget {
  const _FrameMessage({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: Sizes.iconLg, color: palette.textMuted),
            const SizedBox(height: Space.sm),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TypeTokens.bodySmall.copyWith(color: palette.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenExternally extends StatelessWidget {
  const _OpenExternally({required this.path});

  final String path;

  Future<void> _open(BuildContext context) async {
    var opened = false;
    try {
      final result = await Process.run('xdg-open', [path]);
      opened = result.exitCode == 0;
    } on ProcessException {
      opened = false;
    }
    if (opened) return;
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No video player found to open the file.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: () => _open(context),
          icon: const Icon(AppIcons.play, size: Sizes.iconSm),
          label: const Text('Open in video player'),
        ),
        const SizedBox(height: Space.sm),
        SelectableText(
          path,
          style: TypeTokens.mono.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}

/// Plays a local file in place.
///
/// Stateful because it owns the [VideoPlayerController].
class _InlinePlayer extends StatefulWidget {
  const _InlinePlayer({required this.path, required this.aspectRatio});

  final String path;
  final VideoAspectRatio aspectRatio;

  @override
  State<_InlinePlayer> createState() => _InlinePlayerState();
}

class _InlinePlayerState extends State<_InlinePlayer> {
  late final VideoPlayerController _controller;
  var _ready = false;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.path));
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_controller.value.isPlaying) {
      await _controller.pause();
    } else {
      await _controller.play();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (_failed) {
      return _Frame(
        aspectRatio: widget.aspectRatio,
        child: const _FrameMessage(
          icon: AppIcons.warningCircle,
          text: 'This video could not be played on this device.',
        ),
      );
    }
    if (!_ready) {
      return _Frame(
        aspectRatio: widget.aspectRatio,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final playing = _controller.value.isPlaying;
    return _Frame(
      aspectRatio: _controller.value.aspectRatio > 1
          ? VideoAspectRatio.landscape
          : _controller.value.aspectRatio < 1
          ? VideoAspectRatio.portrait
          : VideoAspectRatio.square,
      child: Stack(
        fit: StackFit.expand,
        children: [
          VideoPlayer(_controller),
          Align(
            alignment: AlignmentDirectional.bottomStart,
            child: Padding(
              padding: const EdgeInsets.all(Space.sm),
              child: IconButton.filled(
                tooltip: playing ? 'Pause' : 'Play',
                style: IconButton.styleFrom(
                  backgroundColor: palette.surface,
                  foregroundColor: palette.textPrimary,
                ),
                onPressed: _toggle,
                icon: Icon(
                  playing
                      ? AppIcons.pause
                      : AppIcons.play,
                  size: Sizes.iconMd,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
