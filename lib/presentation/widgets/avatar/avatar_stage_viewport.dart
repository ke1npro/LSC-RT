import 'package:flutter/material.dart';
import '../../../core/theme/avatar_theme.dart';
import '../../../domain/entities/avatar_sign_data.dart';
import 'avatar_pose_painter.dart';

/// Visor reutilizable de estudio para el Avatar con aislamiento de repintado
/// ([RepaintBoundary]) y franja inferior de subtítulo estilo karaoke.
class AvatarStageViewport extends StatelessWidget {
  final AvatarFrame? frame;
  final AvatarTheme theme;
  final AvatarCameraAnchor? cameraAnchor;
  final List<Offset> rightHandTrail;
  final List<Offset> leftHandTrail;
  final List<String> words;
  final int activeWordIndex;
  final String? fallbackSubtitle;
  final Widget? overlayControls;
  final ValueChanged<int>? onWordTap;
  final double borderRadius;

  const AvatarStageViewport({
    super.key,
    required this.frame,
    required this.theme,
    this.cameraAnchor,
    this.rightHandTrail = const [],
    this.leftHandTrail = const [],
    this.words = const [],
    this.activeWordIndex = 0,
    this.fallbackSubtitle,
    this.overlayControls,
    this.onWordTap,
    this.borderRadius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final hasWords = words.isNotEmpty;
    final showCaptionBar =
        hasWords || (fallbackSubtitle != null && fallbackSubtitle!.isNotEmpty);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        decoration: BoxDecoration(
          color: theme.stageBottomColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: theme.rimLightColor.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: AvatarPosePainter(
                  frame: frame,
                  theme: theme,
                  cameraAnchor: cameraAnchor,
                  rightHandTrail: rightHandTrail,
                  leftHandTrail: leftHandTrail,
                ),
              ),
            ),
            if (showCaptionBar)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    18,
                    overlayControls != null ? 116 : 14,
                    12,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.0),
                        Colors.black.withValues(alpha: 0.68),
                        Colors.black.withValues(alpha: 0.84),
                      ],
                    ),
                  ),
                  child: hasWords
                      ? _buildKaraokeWords()
                      : Text(
                          fallbackSubtitle!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFD8E2F3),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                ),
              ),
            ?overlayControls,
          ],
        ),
      ),
    );
  }

  Widget _buildKaraokeWords() {
    final safeActive = activeWordIndex.clamp(0, words.length - 1);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: List.generate(words.length, (idx) {
        final isActive = idx == safeActive;
        final isPast = idx < safeActive;
        final chip = AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: isActive ? 10 : 6,
            vertical: isActive ? 4 : 2,
          ),
          decoration: BoxDecoration(
            color: isActive
                ? theme.rimLightColor.withValues(alpha: 0.24)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isActive
                ? Border.all(
                    color: theme.rimLightColor.withValues(alpha: 0.85),
                    width: 1.2,
                  )
                : null,
          ),
          child: Text(
            words[idx],
            style: TextStyle(
              color: isActive
                  ? Colors.white
                  : (isPast
                      ? Colors.white.withValues(alpha: 0.72)
                      : Colors.white.withValues(alpha: 0.48)),
              fontSize: isActive ? 15.5 : 13.0,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
              letterSpacing: isActive ? 0.3 : 0.1,
            ),
          ),
        );
        if (onWordTap == null) return chip;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onWordTap!(idx),
          child: chip,
        );
      }),
    );
  }
}
