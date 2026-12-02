import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_language_app/core/utils/dictionary_import_validator.dart';
import 'package:sign_language_app/data/datasources/encrypted_file_datasource.dart';
import 'package:sign_language_app/data/datasources/local_storage_datasource.dart';
import 'package:sign_language_app/data/datasources/secure_storage_datasource.dart';
import 'package:sign_language_app/data/repositories/dictionary_repository_impl.dart';
import 'package:sign_language_app/data/repositories/settings_repository_impl.dart';
import 'package:sign_language_app/presentation/widgets/preloaded_sign_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Preloaded signs from base dataset', () {
    test('assets/lsc_preloaded_signs.json loads 50 valid preloaded signs and toggles cleanly',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('lsc_preloaded_test');
      try {
        final localStorage = LocalStorageDataSource();
        final settings = SettingsRepositoryImpl(localStorage);
        await settings.initialize();
        expect(settings.showPreloadedSigns, isTrue);

        final repo = DictionaryRepositoryImpl(
          EncryptedFileDataSource(SecureStorageDataSource(legacyStorage: localStorage)),
          baseDir: tempDir,
          settingsRepository: settings,
        );
        final rawAsset = await rootBundle.loadString('assets/lsc_preloaded_signs.json');
        final decodedAsset = jsonDecode(rawAsset) as Map<String, dynamic>;
        expect((decodedAsset['signs'] as List).length, 50);

        await repo.initialize();

        expect(repo.preloadedSignsCount, 50);
        expect(repo.allSigns.length, 50);
        expect(repo.allSigns.every((s) => s.isPreloaded), isTrue);
        expect(
          repo.allSigns.every(
            (s) => s.videoAssetPath != null && s.videoAssetPath!.endsWith('.mp4'),
          ),
          isTrue,
        );
        expect(
          repo.allSigns.every(
            (s) =>
                s.sourceAspect != null &&
                (s.sourceAspect! - (16.0 / 9.0)).abs() < 0.01,
          ),
          isTrue,
        );
        expect(
          repo.allSigns.every((s) => DictionaryImportValidator.isValidSignJson(s.toJson())),
          isTrue,
        );

        await repo.setPreloadedSignsEnabled(false);
        expect(repo.allSigns, isEmpty);

        await repo.setPreloadedSignsEnabled(true);
        expect(repo.allSigns.length, 50);
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('SettingsRepositoryImpl persists showPreloadedSigns flag', () async {
      final repo1 = SettingsRepositoryImpl(LocalStorageDataSource());
      await repo1.initialize();
      expect(repo1.showPreloadedSigns, isTrue);

      await repo1.setShowPreloadedSigns(false);
      expect(repo1.showPreloadedSigns, isFalse);

      final repo2 = SettingsRepositoryImpl(LocalStorageDataSource());
      await repo2.initialize();
      expect(repo2.showPreloadedSigns, isFalse);
    });

    testWidgets('PreloadedSignBadge displays P indicator', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: PreloadedSignBadge(compact: true)),
          ),
        ),
      );
      expect(find.text('P'), findsOneWidget);
    });
  });
}
