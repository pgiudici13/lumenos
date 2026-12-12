/// Formattazione dei numeri e dei tempi. Nessuna libreria: le stringhe sono
/// poche e fisse, da `docs/DESIGN.md`.
library;

/// "7°" oppure "7,4°": un decimale solo quando serve.
String gradi(double valore) {
  final tondo = valore == valore.roundToDouble();
  return '${tondo ? valore.round().toString() : valore.toStringAsFixed(1)}°';
}

/// "3° / 10°"
String minMax(double min, double max) => '${gradi(min)} / ${gradi(max)}';

/// "3° / 10° · 6 m/s": arrotondato, per gli spazi stretti.
String minMaxVento(double min, double max, double ventoTotale) {
  final a = min.round();
  final b = max.round();
  return '$a° / $b° · ${ventoTotale.round()} m/s';
}

/// "6 m/s"
String vento(double valore) => '${valore.round()} m/s';

/// "1:33" per una durata sotto l'ora.
String tempo(Duration d) {
  final minuti = d.inMinutes;
  final secondi = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minuti:$secondi';
}
