import 'package:flutter/foundation.dart';
import '../../core/config/offline_video_config.dart';
import '../../core/services/biometric_auth_service.dart';
import '../../domain/repositories/i_dictionary_repository.dart';
import '../../domain/repositories/i_settings_repository.dart';
import '../../domain/repositories/i_sign_repository.dart';
import '../../domain/repositories/i_vision_repository.dart';

class SettingsViewModel extends ChangeNotifier {
  final ISettingsRepository _settingsRepository;
  final ISignRepository _signRepository;
  final IVisionRepository? _visionRepository;
  final IDictionaryRepository? _dictionaryRepository;
  final BiometricAuthService _biometricService;

  SettingsViewModel(
    this._settingsRepository,
    this._signRepository, [
    this._visionRepository,
    BiometricAuthService? biometricService,
    this._dictionaryRepository,
  ]) : _biometricService = biometricService ?? BiometricAuthService();

  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  bool get showMediaPipeOverlay => _settingsRepository.showMediaPipeOverlay;
  bool get showFaceDetection => _settingsRepository.showFaceDetection;
  bool get showTeachingMediaPipeOverlay =>
      _settingsRepository.showTeachingMediaPipeOverlay;
  int get modelRotationDegrees => _settingsRepository.modelRotationDegrees;
  bool get useGpuDelegate => _settingsRepository.useGpuDelegate;
  bool get highPerformanceCamera => _settingsRepository.highPerformanceCamera;
  bool get hasSeenOnboarding => _settingsRepository.hasSeenOnboarding;
  int get offlineVideoFps => _settingsRepository.offlineVideoFps;
  String get offlineQualityPreset => _settingsRepository.offlineQualityPreset;
  int get offlineProcessingThreads => _settingsRepository.offlineProcessingThreads;
  int get maxProcessingThreads => OfflineVideoConfig.maxProcessingThreads;
  String get appThemeId => _settingsRepository.appThemeId;
  bool get showPreloadedSigns => _settingsRepository.showPreloadedSigns;
  int get preloadedSignsCount => _dictionaryRepository?.preloadedSignsCount ?? 0;

  // Estado del Dataset y Overrides
  int get factorySignsCount => _signRepository.factorySignsCount;
  int get customOverridesCount => _signRepository.customOverridesCount;
  bool get hasCustomOverrides => _signRepository.hasCustomOverrides;

  Future<void> initialize() async {
    await _settingsRepository.initialize();
    await _signRepository.initialize();
    await _dictionaryRepository?.setPreloadedSignsEnabled(
      _settingsRepository.showPreloadedSigns,
    );
    _visionRepository?.setFaceDetectionEnabled(_settingsRepository.showFaceDetection);
    _visionRepository?.setRotation(_settingsRepository.modelRotationDegrees);
    _visionRepository?.setUseGpu(_settingsRepository.useGpuDelegate);
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> setShowMediaPipeOverlay(bool value) async {
    await _settingsRepository.setShowMediaPipeOverlay(value);
    notifyListeners();
  }

  Future<void> setShowFaceDetection(bool value) async {
    await _settingsRepository.setShowFaceDetection(value);
    _visionRepository?.setFaceDetectionEnabled(value);
    notifyListeners();
  }

  Future<void> setShowTeachingMediaPipeOverlay(bool value) async {
    await _settingsRepository.setShowTeachingMediaPipeOverlay(value);
    notifyListeners();
  }

  Future<void> setModelRotationDegrees(int value) async {
    await _settingsRepository.setModelRotationDegrees(value);
    _visionRepository?.setRotation(value);
    notifyListeners();
  }

  Future<void> setUseGpuDelegate(bool value) async {
    await _settingsRepository.setUseGpuDelegate(value);
    _visionRepository?.setUseGpu(value);
    notifyListeners();
  }

  Future<void> setHighPerformanceCamera(bool value) async {
    await _settingsRepository.setHighPerformanceCamera(value);
    notifyListeners();
  }

  Future<void> markOnboardingSeen() async {
    await _settingsRepository.setHasSeenOnboarding(true);
    notifyListeners();
  }

  Future<void> setOfflineVideoFps(int value) async {
    await _settingsRepository.setOfflineVideoFps(value);
    notifyListeners();
  }

  Future<void> setOfflineQualityPreset(String value) async {
    await _settingsRepository.setOfflineQualityPreset(value);
    notifyListeners();
  }

  Future<void> setOfflineProcessingThreads(int value) async {
    await _settingsRepository.setOfflineProcessingThreads(value);
    notifyListeners();
  }

  /// Cambia el tema visual global de la aplicación y persiste la elección.
  Future<void> setAppThemeId(String value) async {
    await _settingsRepository.setAppThemeId(value);
    notifyListeners();
  }

  /// Activa o desactiva las señas precargadas del banco base en el diccionario.
  Future<void> setShowPreloadedSigns(bool value) async {
    await _settingsRepository.setShowPreloadedSigns(value);
    await _dictionaryRepository?.setPreloadedSignsEnabled(value);
    notifyListeners();
  }

  Future<bool> restoreFactoryDataset({bool requireBiometrics = true}) async {
    if (requireBiometrics) {
      final authenticated = await _biometricService.authenticate(
        reason: 'Verifica tu identidad para restablecer las calibraciones biometricas locales',
      );
      if (!authenticated) return false;
    }
    await _signRepository.clearCustomSigns();
    notifyListeners();
    return true;
  }
}
