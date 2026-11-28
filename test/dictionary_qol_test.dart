import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_language_app/data/datasources/encrypted_file_datasource.dart';
import 'package:sign_language_app/data/datasources/local_storage_datasource.dart';
import 'package:sign_language_app/data/datasources/secure_storage_datasource.dart';
import 'package:sign_language_app/data/repositories/dictionary_repository_impl.dart';
import 'package:sign_language_app/data/repositories/settings_repository_impl.dart';
import 'package:sign_language_app/domain/entities/hand_pose.dart';
import 'package:sign_language_app/domain/entities/landmark_point.dart';
import 'package:sign_language_app/domain/entities/recorded_sign.dart';
import 'package:sign_language_app/domain/services/sign_name_matcher.dart';
import 'package:sign_language_app/presentation/viewmodels/dictionary_viewmodel.dart';

RecordedSign _makeSign(String id, String word, {double offsetX = 0.4}) {
  final hand = HandPose(
    landmarks: List.generate(
      21,
      (i) => LandmarkPoint(x: offsetX + i * 0.004, y: 0.5 - i * 0.004),
    ),
  );
  return RecordedSign(
    id: id,
    word: word,
    category: 'General',
    requiredHands: 1,
    fps: 20,
    detectionRate: 1.0,
    averageConfidence: 0.95,
    totalTakesEvaluated: 1,
    createdAt: DateTime(2026, 1, 1),
    frames: List.generate(
      8,
      (i) => SignFrameLandmarks(frameIndex: i, timestampMs: i * 50, hands: [hand]),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final memStore = <String, String>{};
    const secureChannel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (call) async {
      final args = (call.arguments as Map?) ?? {};
      final key = args['key'] as String?;
      switch (call.method) {
        case 'read':
          return key == null ? null : memStore[key];
        case 'write':
          if (key != null) memStore[key] = args['value'] as String? ?? '';
          return null;
        case 'delete':
          if (key != null) memStore.remove(key);
          return null;
        case 'deleteAll':
          memStore.clear();
          return null;
        default:
          return null;
      }
    });
  });

  group('SignNameMatcher (accent-agnostic)', () {
    test('detects exact normalized match ignoring accents and case', () {
      final existing = [
        _makeSign('papa_1', 'PAPÁ'),
        _makeSign('adios_1', 'ADIÓS'),
      ];

      final m1 = SignNameMatcher.findSimilarNames('papa', existing);
      expect(m1.length, 1);
      expect(m1.first.isExactNormalized, isTrue);
      expect(m1.first.existingSign.word, 'PAPÁ');

      final m2 = SignNameMatcher.findSimilarNames('ADIOS', existing);
      expect(m2.length, 1);
      expect(m2.first.isExactNormalized, isTrue);
      expect(m2.first.existingSign.word, 'ADIÓS');
    });

    test('detects close edit-distance name similarity', () {
      final existing = [_makeSign('gracias_1', 'GRACIAS')];
      final matches = SignNameMatcher.findSimilarNames('GRACIA', existing);
      expect(matches.length, 1);
      expect(matches.first.isExactNormalized, isFalse);
      expect(matches.first.editDistance, 1);
    });
  });

  group('Individual disable, selective export and selective import', () {
    test('disabling individual preloaded and user signs persists and hides from allSigns',
        () async {
      final tmp = await Directory.systemTemp.createTemp('lsc_qol_test');
      try {
        final local = LocalStorageDataSource();
        final settings = SettingsRepositoryImpl(local);
        await settings.initialize();
        final repo = DictionaryRepositoryImpl(
          EncryptedFileDataSource(SecureStorageDataSource(legacyStorage: local)),
          baseDir: tmp,
          settingsRepository: settings,
        );
        await repo.initialize();
        await repo.saveRecordedSign(_makeSign('custom_1', 'PRUEBA'));

        final initialCount = repo.allSigns.length;
        expect(initialCount, 51);

        final firstPreloaded = repo.allSigns.firstWhere((s) => s.isPreloaded);
        await repo.setSignDisabled(firstPreloaded.id, true);
        await repo.setSignDisabled('custom_1', true);

        expect(repo.isSignDisabled(firstPreloaded.id), isTrue);
        expect(repo.isSignDisabled('custom_1'), isTrue);
        expect(repo.allSigns.length, initialCount - 2);
        expect(repo.allSignsIncludingDisabled.length, initialCount);

        // Reload in new repository instance -> persistence verified
        final settings2 = SettingsRepositoryImpl(local);
        await settings2.initialize();
        final repo2 = DictionaryRepositoryImpl(
          EncryptedFileDataSource(SecureStorageDataSource(legacyStorage: local)),
          baseDir: tmp,
          settingsRepository: settings2,
        );
        await repo2.initialize();
        expect(repo2.isSignDisabled(firstPreloaded.id), isTrue);
        expect(repo2.isSignDisabled('custom_1'), isTrue);
        expect(repo2.allSigns.length, initialCount - 2);
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('selective export and selective import with conflict analysis', () async {
      final tmp = await Directory.systemTemp.createTemp('lsc_qol_export_test');
      try {
        final local = LocalStorageDataSource();
        final settings = SettingsRepositoryImpl(local);
        await settings.initialize();
        await settings.setShowPreloadedSigns(false);

        final repo = DictionaryRepositoryImpl(
          EncryptedFileDataSource(SecureStorageDataSource(legacyStorage: local)),
          baseDir: tmp,
          settingsRepository: settings,
        );
        await repo.initialize();

        final s1 = _makeSign('sign_a', 'PAPÁ', offsetX: 0.2);
        final s2 = _makeSign('sign_b', 'CASA', offsetX: 0.7);
        await repo.saveRecordedSign(s1);
        await repo.saveRecordedSign(s2);

        // Selective export of only sign_b
        final exportedJson = await repo.exportDictionaryJson(signIds: {'sign_b'});
        final decoded = jsonDecode(exportedJson) as Map<String, dynamic>;
        expect(decoded['signCount'], 1);
        expect((decoded['signs'] as List).length, 1);

        // Analyze import containing a name collision ("PAPA" vs "PAPÁ") and a clean new sign
        final importPayload = jsonEncode({
          'format': 'LSC_OFFLINE_DICTIONARY',
          'version': 1,
          'signs': [
            _makeSign('imp_1', 'PAPA', offsetX: 0.2).toJson(),
            _makeSign('imp_2', 'AGUA', offsetX: 0.8).toJson(),
          ],
        });

        final vm = DictionaryViewModel(repo);
        final analyses = vm.analyzeImportJson(importPayload);
        expect(analyses.length, 2);
        expect(analyses[0].hasNameCollision, isTrue);
        expect(analyses[0].hasGestureCollision, isTrue);
        expect(analyses[1].hasNameCollision, isFalse);

        final importedCount = await vm.importSelectedSigns([analyses[1].sign]);
        expect(importedCount, 1);
        expect(repo.getSignById('imp_2')?.word, 'AGUA');
        expect(repo.getSignById('imp_1'), isNull);
      } finally {
        await tmp.delete(recursive: true);
      }
    });
  });
}
