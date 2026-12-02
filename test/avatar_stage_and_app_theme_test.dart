import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_language_app/core/theme/app_theme.dart';
import 'package:sign_language_app/data/datasources/avatar_motion_datasource.dart';
import 'package:sign_language_app/data/datasources/local_storage_datasource.dart';
import 'package:sign_language_app/data/repositories/settings_repository_impl.dart';
import 'package:sign_language_app/domain/entities/avatar_sign_data.dart';
import 'package:sign_language_app/domain/entities/hand_pose.dart';
import 'package:sign_language_app/domain/entities/landmark_point.dart';
import 'package:sign_language_app/domain/entities/recorded_sign.dart';
import 'package:sign_language_app/domain/usecases/compose_avatar_response_usecase.dart';
import 'package:sign_language_app/presentation/viewmodels/avatar_viewmodel.dart';
import 'package:sign_language_app/presentation/widgets/avatar/avatar_stage_viewport.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppColors.setActiveTheme(AppColors.themeDarkNeon);
  });

  tearDown(() {
    AppColors.setActiveTheme(AppColors.themeDarkNeon);
  });

  group('AppColors & White-Green Theme', () {
    test('switches cleanly between dark_neon and white_green palettes', () {
      expect(AppColors.isLight, isFalse);
      expect(AppColors.activeThemeId, AppColors.themeDarkNeon);

      final lightTheme = AppTheme.buildTheme(AppColors.themeWhiteGreen);
      expect(AppColors.isLight, isTrue);
      expect(AppColors.activeThemeId, AppColors.themeWhiteGreen);
      expect(lightTheme.brightness, Brightness.light);
      expect(AppColors.surface, const Color(0xFFFFFFFF));
      expect(AppColors.onAccent, const Color(0xFFFFFFFF));
      // El acento primario es verde (componente G > R y G > B).
      expect(
        (AppColors.cyanAccent.g * 255).round(),
        greaterThan((AppColors.cyanAccent.r * 255).round()),
      );
      expect(
        (AppColors.cyanAccent.g * 255).round(),
        greaterThan((AppColors.cyanAccent.b * 255).round()),
      );
    });

    test('SettingsRepositoryImpl persists appThemeId', () async {
      final repo1 = SettingsRepositoryImpl(LocalStorageDataSource());
      await repo1.initialize();
      expect(repo1.appThemeId, AppColors.themeDarkNeon);

      await repo1.setAppThemeId(AppColors.themeWhiteGreen);
      expect(repo1.appThemeId, AppColors.themeWhiteGreen);
      expect(AppColors.activeThemeId, AppColors.themeWhiteGreen);

      final repo2 = SettingsRepositoryImpl(LocalStorageDataSource());
      await repo2.initialize();
      expect(repo2.appThemeId, AppColors.themeWhiteGreen);
    });
  });

  group('Avatar studio stage, stable camera anchor and real FPS timing', () {
    test('AvatarCameraAnchor uses median to ignore single-frame shoulder spikes', () {
      final frames = <AvatarFrame>[
        for (int i = 0; i < 9; i++)
          const AvatarFrame(
            pose: {
              'left_shoulder': AvatarPoint(0.62, 0.40),
              'right_shoulder': AvatarPoint(0.38, 0.40),
            },
            hasLeftHand: false,
            hasRightHand: false,
          ),
        // Cuadro atípico con hombros desplazados.
        const AvatarFrame(
          pose: {
            'left_shoulder': AvatarPoint(0.90, 0.15),
            'right_shoulder': AvatarPoint(0.10, 0.15),
          },
          hasLeftHand: false,
          hasRightHand: false,
        ),
      ];

      final anchor = AvatarCameraAnchor.fromFrames(frames);
      expect(anchor.centerNormX, closeTo(0.50, 0.001));
      expect(anchor.centerNormY, closeTo(0.40, 0.001));
      expect(anchor.spanNormX, closeTo(0.24, 0.001));
    });

    test('ComposeAvatarResponseUseCase preserves per-sign FPS timing', () {
      final hand = HandPose(
        landmarks: List.generate(
          21,
          (i) => LandmarkPoint(x: 0.45 + i * 0.002, y: 0.55 - i * 0.002),
        ),
      );
      final sign20Fps = RecordedSign(
        id: 'hola_1',
        word: 'HOLA',
        category: 'Saludos',
        requiredHands: 1,
        fps: 20.0,
        detectionRate: 1.0,
        averageConfidence: 0.95,
        totalTakesEvaluated: 1,
        createdAt: DateTime(2026, 1, 1),
        frames: List.generate(
          5,
          (i) => SignFrameLandmarks(
            frameIndex: i,
            timestampMs: i * 50,
            hands: [hand],
          ),
        ),
      );

      final composed = ComposeAvatarResponseUseCase().execute(
        text: 'Hola',
        dictionarySigns: [sign20Fps],
      );

      expect(composed.frames.length, 5);
      expect(composed.frames[0].timestampMs, 0);
      expect(composed.frames[1].timestampMs, 50);
      expect(composed.frames[4].timestampMs, 200);
    });

    testWidgets('AvatarStageViewport renders karaoke words and rest state cleanly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 360,
              height: 420,
              child: AvatarStageViewport(
                frame: null,
                theme: AvatarTheme.interpreter(),
                words: const ['Buenos días', 'Papá'],
                activeWordIndex: 1,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Buenos días'), findsOneWidget);
      expect(find.text('Papá'), findsOneWidget);
    });

    testWidgets('White-Green light theme preserves readable text/surface contrast',
        (tester) async {
      final lightTheme = AppTheme.buildTheme(AppColors.themeWhiteGreen);
      await tester.pumpWidget(
        MaterialApp(
          theme: lightTheme,
          home: Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                color: AppColors.surface,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Diccionario LSC',
                      style: TextStyle(color: AppColors.textPrimary),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Todas',
                        style: TextStyle(color: AppColors.onAccent),
                      ),
                      selected: true,
                      selectedColor: AppColors.cyanAccent,
                      onSelected: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(AppColors.isLight, isTrue);
      expect(AppColors.textPrimary.computeLuminance(), lessThan(0.2));
      expect(AppColors.surface.computeLuminance(), greaterThan(0.9));
      expect(AppColors.onAccent, const Color(0xFFFFFFFF));
      expect(find.text('Diccionario LSC'), findsOneWidget);
    });

    test('AvatarViewModel.seekToWord jumps to chosen word and replay restarts from it', () {
      final vm = AvatarViewModel(AvatarMotionDataSource());
      AvatarSignData makeWord(String id, String label, int count) {
        return AvatarSignData(
          id: id,
          signId: id,
          displayName: label,
          category: 'Test',
          type: 'UNIMANUAL',
          totalFrames: count,
          fps: 20.0,
          durationSeconds: count / 20.0,
          apexFrame: count ~/ 2,
          pedagogicalMetadata: PedagogicalMetadata.fromJson(null),
          frames: List.generate(
            count,
            (_) => const AvatarFrame(
              pose: {},
              hasLeftHand: false,
              hasRightHand: false,
            ),
          ),
        );
      }

      vm.addWordToSentence(makeWord('hola', 'Hola', 10));
      vm.addWordToSentence(makeWord('a', 'A', 12));
      vm.addWordToSentence(makeWord('b', 'B', 14));

      // Con 8 frames de transición entre palabras: Hola=[0..9], A=[18..29], B=[38..51]
      vm.seekToWord(1, playImmediately: false);
      expect(vm.currentWordIndex, 1);
      expect(vm.currentWordDisplayName, 'A');
      expect(vm.loopStartWordIndex, 1);
      expect(vm.currentFrameIndex, 18);

      vm.seekToFrame(45);
      expect(vm.currentWordIndex, 2);

      vm.replay();
      expect(vm.currentFrameIndex, 18);
      expect(vm.currentWordIndex, 1);
      expect(vm.isPlaying, isTrue);

      vm.dispose();
    });
  });
}
