import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../../core/theme/avatar_theme.dart';
import '../../../domain/entities/avatar_sign_data.dart';
import 'avatar_stage_viewport.dart';

/// Visor de estudio que reproduce el video real de entrenamiento (~360p) para
/// señas precargadas, con la misma franja de subtítulo tipo karaoke y fallback
/// automático a [AvatarStageViewport] si el archivo falla o no está disponible.
class PreloadedVideoStage extends StatefulWidget {
  final String videoAssetPath;
  final bool isPlaying;
  final double playbackSpeed;
  final bool looping;
  final AvatarFrame? fallbackFrame;
  final AvatarTheme fallbackTheme;
  final AvatarCameraAnchor? fallbackAnchor;
  final List<String> words;
  final int activeWordIndex;
  final String? fallbackSubtitle;
  final ValueChanged<int>? onWordTap;
  final double borderRadius;

  const PreloadedVideoStage({
    super.key,
    required this.videoAssetPath,
    this.isPlaying = true,
    this.playbackSpeed = 1.0,
    this.looping = true,
    this.fallbackFrame,
    this.fallbackTheme = const AvatarTheme(),
    this.fallbackAnchor,
    this.words = const [],
    this.activeWordIndex = 0,
    this.fallbackSubtitle,
    this.onWordTap,
    this.borderRadius = 22,
  });

  @override
  State<PreloadedVideoStage> createState() => _PreloadedVideoStageState();
}

class _PreloadedVideoStageState extends State<PreloadedVideoStage> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initController(widget.videoAssetPath);
  }

  @override
  void didUpdateWidget(covariant PreloadedVideoStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoAssetPath != widget.videoAssetPath) {
      _disposeController();
      _initController(widget.videoAssetPath);
      return;
    }
    final ctrl = _controller;
    if (ctrl != null && _initialized) {
      if (oldWidget.playbackSpeed != widget.playbackSpeed) {
        ctrl.setPlaybackSpeed(widget.playbackSpeed.clamp(0.25, 2.0));
      }
      if (oldWidget.isPlaying != widget.isPlaying) {
        if (widget.isPlaying) {
          ctrl.play();
        } else {
          ctrl.pause();
        }
      }
    }
  }

  Future<void> _initController(String assetPath) async {
    setState(() {
      _initialized = false;
      _hasError = false;
    });
    try {
      final ctrl = VideoPlayerController.asset(assetPath);
      await ctrl.initialize();
      await ctrl.setLooping(widget.looping);
      await ctrl.setPlaybackSpeed(widget.playbackSpeed.clamp(0.25, 2.0));
      if (widget.isPlaying) {
        await ctrl.play();
      }
      if (!mounted || widget.videoAssetPath != assetPath) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _initialized = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
      });
    }
  }

  void _disposeController() {
    _controller?.dispose();
    _controller = null;
    _initialized = false;
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return AvatarStageViewport(
        frame: widget.fallbackFrame,
        theme: widget.fallbackTheme,
        cameraAnchor: widget.fallbackAnchor,
        words: widget.words,
        activeWordIndex: widget.activeWordIndex,
        fallbackSubtitle: widget.fallbackSubtitle,
        onWordTap: widget.onWordTap,
        borderRadius: widget.borderRadius,
      );
    }

    final ctrl = _controller;
    final aspect = (ctrl != null && _initialized && ctrl.value.aspectRatio > 0)
        ? ctrl.value.aspectRatio
        : 16 / 9;

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Container(
        decoration: BoxDecoration(
          color: widget.fallbackTheme.stageBottomColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: widget.fallbackTheme.rimLightColor.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_initialized && ctrl != null)
              Center(
                child: AspectRatio(
                  aspectRatio: aspect,
                  child: VideoPlayer(ctrl),
                ),
              )
            else
              Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: widget.fallbackTheme.rimLightColor,
                ),
              ),
            if (widget.words.isNotEmpty ||
                (widget.fallbackSubtitle != null &&
                    widget.fallbackSubtitle!.isNotEmpty))
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.0),
                        Colors.black.withValues(alpha: 0.68),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                  child: widget.words.isNotEmpty
                      ? _buildKaraokeWords()
                      : Text(
                          widget.fallbackSubtitle!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFD8E2F3),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildKaraokeWords() {
    final safeActive = widget.activeWordIndex.clamp(0, widget.words.length - 1);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: List.generate(widget.words.length, (idx) {
        final isActive = idx == safeActive;
        final chip = Container(
          padding: EdgeInsets.symmetric(
            horizontal: isActive ? 10 : 6,
            vertical: isActive ? 4 : 2,
          ),
          decoration: BoxDecoration(
            color: isActive
                ? widget.fallbackTheme.rimLightColor.withValues(alpha: 0.24)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isActive
                ? Border.all(
                    color: widget.fallbackTheme.rimLightColor
                        .withValues(alpha: 0.85),
                    width: 1.2,
                  )
                : null,
          ),
          child: Text(
            widget.words[idx],
            style: TextStyle(
              color: isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.65),
              fontSize: isActive ? 15.0 : 12.5,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        );
        if (widget.onWordTap == null) return chip;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onWordTap!(idx),
          child: chip,
        );
      }),
    );
  }
}
