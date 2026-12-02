import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/avatar_theme.dart';
import '../../../viewmodels/avatar_viewmodel.dart';
import '../../../widgets/avatar/avatar_stage_viewport.dart';
import '../../../widgets/avatar/preloaded_video_stage.dart';

class AvatarPlaybackDialog extends StatelessWidget {
  final AvatarViewModel viewModel;

  const AvatarPlaybackDialog({super.key, required this.viewModel});

  static Future<void> show(BuildContext context, AvatarViewModel vm) {
    vm.play();
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AvatarPlaybackDialog(viewModel: vm),
    ).then((_) => vm.stop());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final progress = viewModel.totalFrames > 0
            ? viewModel.currentFrameIndex / viewModel.totalFrames
            : 0.0;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              constraints:
                  const BoxConstraints(maxWidth: 480, maxHeight: 680),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.glassBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: AppColors.isLight ? 0.18 : 0.5),
                    blurRadius: 30,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Column(
                children: [
                  // 1. Barra superior del modal
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color:
                                AppColors.cyanAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.accessibility_new_rounded,
                            color: AppColors.cyanAccent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Interpretación LSC',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Estudio de Interpretación Digital',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded,
                              color: AppColors.textSecondary),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),

                  Divider(height: 1, color: AppColors.glassBorder),

                  // 2. Escenario de estudio (Video real ~360p para precargadas o Avatar dinámico)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: (viewModel.preferRealVideo &&
                              viewModel.currentWordVideoAssetPath != null)
                          ? PreloadedVideoStage(
                              videoAssetPath:
                                  viewModel.currentWordVideoAssetPath!,
                              isPlaying: viewModel.isPlaying,
                              playbackSpeed: viewModel.playbackSpeed,
                              looping: true,
                              fallbackFrame: viewModel.currentFrame,
                              fallbackTheme: viewModel.currentFrameTheme,
                              fallbackAnchor: viewModel.currentCameraAnchor,
                              words: viewModel.sentenceWords,
                              activeWordIndex: viewModel.currentWordIndex,
                              fallbackSubtitle:
                                  'Intérprete en posición de reposo',
                              onWordTap: viewModel.seekToWord,
                              borderRadius: 20,
                            )
                          : AvatarStageViewport(
                              frame: viewModel.currentFrame,
                              theme: viewModel.currentFrameTheme,
                              cameraAnchor: viewModel.currentCameraAnchor,
                              rightHandTrail: viewModel.rightHandTrail,
                              leftHandTrail: viewModel.leftHandTrail,
                              words: viewModel.sentenceWords,
                              activeWordIndex: viewModel.currentWordIndex,
                              fallbackSubtitle:
                                  'Intérprete en posición de reposo',
                              onWordTap: viewModel.seekToWord,
                              borderRadius: 20,
                            ),
                    ),
                  ),

                  // 3. Barra de progreso cinemático
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: AppColors.surfaceGlassLight,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.cyanAccent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${(progress * 100).toInt()}%',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 4. Controles de Reproducción y Estilo
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.replay_rounded,
                              color: AppColors.textSecondary),
                          tooltip: 'Reiniciar',
                          onPressed: () => viewModel.replay(),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.cyanAccent,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.cyanAccent
                                    .withValues(alpha: 0.32),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: Icon(
                              viewModel.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: AppColors.onAccent,
                              size: 28,
                            ),
                            onPressed: () {
                              if (viewModel.isPlaying) {
                                viewModel.pause();
                              } else {
                                viewModel.play();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        PopupMenuButton<double>(
                          tooltip: 'Velocidad de reproducción',
                          initialValue: viewModel.playbackSpeed,
                          onSelected: (speed) =>
                              viewModel.setPlaybackSpeed(speed),
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                                value: 0.5, child: Text('0.5x (Lento)')),
                            PopupMenuItem(
                                value: 1.0, child: Text('1.0x (Normal)')),
                            PopupMenuItem(
                                value: 1.5, child: Text('1.5x (Rápido)')),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.glassBorder),
                            ),
                            child: Text(
                              '${viewModel.playbackSpeed}x',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (viewModel.sentenceHasAnyPreloadedVideo) ...[
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => viewModel.toggleVisualMode(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: AppColors.glassBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    viewModel.preferRealVideo
                                        ? Icons.accessibility_new_rounded
                                        : Icons.ondemand_video_rounded,
                                    color: AppColors.mintGreen,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    viewModel.preferRealVideo
                                        ? 'Avatar'
                                        : 'Video',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        PopupMenuButton<AvatarTheme>(
                          tooltip: 'Estilo Visual del Avatar',
                          onSelected: (t) => viewModel.setTheme(t),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: AvatarTheme.interpreter(),
                              child: const Text('Intérprete Estudio'),
                            ),
                            PopupMenuItem(
                              value: AvatarTheme.character(),
                              child: const Text('Personaje Azul'),
                            ),
                            PopupMenuItem(
                              value: AvatarTheme.highContrast(),
                              child: const Text('Alto Contraste Didáctico'),
                            ),
                            PopupMenuItem(
                              value: AvatarTheme.emerald(),
                              child: const Text('Esmeralda'),
                            ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.glassBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.palette_outlined,
                                    color: AppColors.cyanAccent, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  'Estilo',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
