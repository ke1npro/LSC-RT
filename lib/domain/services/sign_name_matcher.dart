import '../entities/recorded_sign.dart';

/// Resultado de coincidencia de nombre (agnóstico a tildes y mayúsculas).
class SignNameMatch {
  final RecordedSign existingSign;
  final bool isExactNormalized;
  final int editDistance;

  const SignNameMatch({
    required this.existingSign,
    required this.isExactNormalized,
    required this.editDistance,
  });
}

/// Utilidad para comparar nombres de señas ignorando tildes, mayúsculas y espacios extra.
class SignNameMatcher {
  SignNameMatcher._();

  static const Map<String, String> _diacritics = {
    'Á': 'A',
    'À': 'A',
    'Ä': 'A',
    'Â': 'A',
    'É': 'E',
    'È': 'E',
    'Ë': 'E',
    'Ê': 'E',
    'Í': 'I',
    'Ì': 'I',
    'Ï': 'I',
    'Î': 'I',
    'Ó': 'O',
    'Ò': 'O',
    'Ö': 'O',
    'Ô': 'O',
    'Ú': 'U',
    'Ù': 'U',
    'Ü': 'U',
    'Û': 'U',
  };

  /// Normaliza un nombre eliminando tildes/diéresis y colapsando espacios.
  static String normalize(String raw) {
    final upper = raw.trim().toUpperCase();
    final sb = StringBuffer();
    for (final rune in upper.runes) {
      final ch = String.fromCharCode(rune);
      sb.write(_diacritics[ch] ?? ch);
    }
    return sb.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Busca señas con nombre equivalente (sin tildes) o muy cercano (distancia de edición).
  static List<SignNameMatch> findSimilarNames(
    String candidateWord,
    List<RecordedSign> existingSigns, {
    String? ignoreSignId,
  }) {
    final normCandidate = normalize(candidateWord);
    if (normCandidate.isEmpty) return const [];

    final matches = <SignNameMatch>[];
    for (final sign in existingSigns) {
      if (ignoreSignId != null && sign.id == ignoreSignId) continue;
      final normExisting = normalize(sign.word);
      if (normExisting.isEmpty) continue;

      if (normCandidate == normExisting) {
        matches.add(
          SignNameMatch(
            existingSign: sign,
            isExactNormalized: true,
            editDistance: 0,
          ),
        );
        continue;
      }

      final maxAllowedDist = normCandidate.length >= 7 ? 2 : (normCandidate.length >= 4 ? 1 : 0);
      if (maxAllowedDist > 0) {
        final dist = _levenshtein(normCandidate, normExisting);
        if (dist <= maxAllowedDist) {
          matches.add(
            SignNameMatch(
              existingSign: sign,
              isExactNormalized: false,
              editDistance: dist,
            ),
          );
        }
      }
    }

    matches.sort((a, b) {
      if (a.isExactNormalized != b.isExactNormalized) {
        return a.isExactNormalized ? -1 : 1;
      }
      return a.editDistance.compareTo(b.editDistance);
    });
    return matches;
  }

  static int _levenshtein(String a, String b) {
    final m = a.length;
    final n = b.length;
    if (m == 0) return n;
    if (n == 0) return m;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);
    for (int i = 1; i <= m; i++) {
      curr[0] = i;
      for (int j = 1; j <= n; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        curr[j] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}
