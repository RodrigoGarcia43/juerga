/// Normalización de puntuaciones: cada juego produce una puntuación "cruda"
/// por jugador (lo que sea que mida ese juego), y aquí se convierte en puntos
/// de sesión según la posición, con una escala fija tipo Fórmula 1. Así un
/// juego de 40 rondas pesa lo mismo que uno de 5.
const List<int> kPositionScale = [10, 7, 5, 4, 3, 2, 1];
const int kLastPlacePenalty = -2;

int _pointsForPosition(int pos, int n) {
  // pos es 0-based.
  if (pos == n - 1) {
    return n >= 4 ? kLastPlacePenalty : 0;
  }
  return pos < kPositionScale.length ? kPositionScale[pos] : 0;
}

/// Devuelve los puntos de sesión por jugador. Empates: se reparte la media
/// de las posiciones empatadas (redondeada). Si todos empatan, nadie suma.
Map<String, int> rankPoints(Map<String, num> raw) {
  final ids = raw.keys.toList();
  final n = ids.length;
  if (n < 2) return {for (final id in ids) id: 0};
  final values = raw.values.toSet();
  if (values.length == 1) return {for (final id in ids) id: 0};

  ids.sort((a, b) => raw[b]!.compareTo(raw[a]!));
  final result = <String, int>{};
  var i = 0;
  while (i < n) {
    var j = i;
    while (j + 1 < n && raw[ids[j + 1]] == raw[ids[i]]) {
      j++;
    }
    var sum = 0;
    for (var p = i; p <= j; p++) {
      sum += _pointsForPosition(p, n);
    }
    final avg = (sum / (j - i + 1)).round();
    for (var p = i; p <= j; p++) {
      result[ids[p]] = avg;
    }
    i = j + 1;
  }
  return result;
}
