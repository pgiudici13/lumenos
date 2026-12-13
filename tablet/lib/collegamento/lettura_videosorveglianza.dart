import '../stato/modelli.dart';

/// Dal JSON del backend allo stato della videosorveglianza sul tablet.
Videosorveglianza leggiVideosorveglianza(
  Map<Object?, Object?> valori,
  Videosorveglianza base,
) {
  return Videosorveglianza(
    stato: valori['stato'] is String ? valori['stato']! as String : base.stato,
    inAttesa: valori['in_attesa'] == true,
    ultimoFrame:
        valori['ultimo_frame'] is String ? valori['ultimo_frame']! as String : base.ultimoFrame,
    frameTotali: valori['frame_totali'] is num
        ? (valori['frame_totali']! as num).round()
        : base.frameTotali,
    movimenti: valori['movimenti'] is num
        ? (valori['movimenti']! as num).round()
        : base.movimenti,
  );
}
