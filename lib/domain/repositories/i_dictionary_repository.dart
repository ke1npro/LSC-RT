import '../entities/recorded_sign.dart';

abstract class IDictionaryRepository {
  Future<void> initialize();
  bool get isLoaded;
  bool get preloadedSignsEnabled;
  int get preloadedSignsCount;
  List<RecordedSign> get allSigns;
  List<RecordedSign> get allSignsIncludingDisabled;
  RecordedSign? getSignById(String id);
  bool isSignDisabled(String id);
  Future<void> setPreloadedSignsEnabled(bool enabled);
  Future<void> setSignDisabled(String id, bool disabled);
  Future<void> saveRecordedSign(RecordedSign sign);
  Future<void> deleteRecordedSign(String id);
  Future<void> clearAllSigns();
  Future<String> exportDictionaryJson({Set<String>? signIds});
  List<RecordedSign> parseImportableSigns(String jsonString);
  Future<int> importSelectedSigns(List<RecordedSign> signs);
  Future<int> importDictionaryJson(String jsonString);
}
