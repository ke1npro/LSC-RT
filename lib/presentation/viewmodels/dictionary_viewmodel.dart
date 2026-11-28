import 'package:flutter/foundation.dart';
import '../../core/utils/app_logger.dart';
import '../../domain/entities/recorded_sign.dart';
import '../../domain/repositories/i_dictionary_repository.dart';
import '../../domain/services/sign_name_matcher.dart';
import '../../domain/usecases/check_sign_similarity_usecase.dart';

class ImportCandidateAnalysis {
  final RecordedSign sign;
  final List<SignNameMatch> nameMatches;
  final SignSimilarityReport similarityReport;

  const ImportCandidateAnalysis({
    required this.sign,
    required this.nameMatches,
    required this.similarityReport,
  });

  bool get hasNameCollision => nameMatches.isNotEmpty;
  bool get hasGestureCollision => similarityReport.hasHighSimilarity;
  bool get hasAnyWarning => hasNameCollision || hasGestureCollision;
}

class DictionaryViewModel extends ChangeNotifier {
  final IDictionaryRepository _dictionaryRepository;
  final CheckSignSimilarityUseCase _similarityUseCase =
      CheckSignSimilarityUseCase();

  DictionaryViewModel(this._dictionaryRepository);

  bool _isLoading = false;
  String _searchQuery = '';
  String _selectedCategory = 'Todas';
  int? _selectedHandsFilter; // null = Todas, 1 = 1 mano, 2 = 2 manos

  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  int? get selectedHandsFilter => _selectedHandsFilter;

  List<RecordedSign> get allSigns => _dictionaryRepository.allSigns;
  List<RecordedSign> get allSignsIncludingDisabled =>
      _dictionaryRepository.allSignsIncludingDisabled;

  bool isSignDisabled(String id) => _dictionaryRepository.isSignDisabled(id);

  List<String> get categories {
    final set = <String>{'Todas'};
    for (final s in allSignsIncludingDisabled) {
      if (s.category.trim().isNotEmpty) {
        set.add(s.category.trim());
      }
    }
    return set.toList();
  }

  List<RecordedSign> get filteredSigns {
    final normQuery = SignNameMatcher.normalize(_searchQuery);
    return allSignsIncludingDisabled.where((sign) {
      if (_selectedCategory != 'Todas' &&
          sign.category.toLowerCase() != _selectedCategory.toLowerCase()) {
        return false;
      }
      if (_selectedHandsFilter != null &&
          sign.requiredHands != _selectedHandsFilter) {
        return false;
      }
      if (normQuery.isNotEmpty) {
        final matchWord = SignNameMatcher.normalize(sign.word).contains(normQuery);
        final matchCat =
            SignNameMatcher.normalize(sign.category).contains(normQuery);
        if (!matchWord && !matchCat) return false;
      }
      return true;
    }).toList();
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _dictionaryRepository.initialize();
    } catch (e) {
      AppLogger.e('DictionaryViewModel: Error al inicializar', e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Notifica cambios en el repositorio (p. ej. al activar/desactivar señas precargadas).
  void refresh() => notifyListeners();

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSelectedHandsFilter(int? hands) {
    _selectedHandsFilter = hands;
    notifyListeners();
  }

  Future<void> deleteSign(String id) async {
    try {
      await _dictionaryRepository.deleteRecordedSign(id);
      notifyListeners();
    } catch (e) {
      AppLogger.e('DictionaryViewModel: Error al eliminar seña', e);
      rethrow;
    }
  }

  Future<void> clearAll() async {
    try {
      await _dictionaryRepository.clearAllSigns();
      notifyListeners();
    } catch (e) {
      AppLogger.e('DictionaryViewModel: Error al limpiar diccionario', e);
      rethrow;
    }
  }

  /// Habilita o deshabilita individualmente cualquier seña (precargada o grabada).
  Future<void> setSignDisabled(String id, bool disabled) async {
    await _dictionaryRepository.setSignDisabled(id, disabled);
    notifyListeners();
  }

  Future<String> exportDictionary({Set<String>? signIds}) async {
    return await _dictionaryRepository.exportDictionaryJson(signIds: signIds);
  }

  /// Parsea señas importables y analiza colisiones de nombre (sin tildes) y gesto.
  List<ImportCandidateAnalysis> analyzeImportJson(String jsonString) {
    final parsed = _dictionaryRepository.parseImportableSigns(jsonString);
    final existing = allSignsIncludingDisabled;
    return parsed.map((candidate) {
      final nameMatches = SignNameMatcher.findSimilarNames(
        candidate.word,
        existing,
        ignoreSignId: candidate.id,
      );
      final similarityReport = _similarityUseCase.execute(
        candidateFrames: candidate.frames,
        requiredHands: candidate.requiredHands,
        existingSigns: existing,
      );
      return ImportCandidateAnalysis(
        sign: candidate,
        nameMatches: nameMatches,
        similarityReport: similarityReport,
      );
    }).toList(growable: false);
  }

  Future<int> importSelectedSigns(List<RecordedSign> signs) async {
    _isLoading = true;
    notifyListeners();
    try {
      return await _dictionaryRepository.importSelectedSigns(signs);
    } catch (e) {
      AppLogger.e('DictionaryViewModel: Error al importar selección', e);
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<int> importDictionary(String jsonString) async {
    _isLoading = true;
    notifyListeners();
    try {
      final count = await _dictionaryRepository.importDictionaryJson(jsonString);
      return count;
    } catch (e) {
      AppLogger.e('DictionaryViewModel: Error al importar diccionario', e);
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
