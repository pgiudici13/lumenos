/// Quanto sfoca il vetro, scelto nelle impostazioni.
///
/// Pieno: 18 (premium). Leggero: 0, nessuna sfocatura: è la via di uscita se il
/// tablet fatica. Sta qui, in un posto senza dipendenze, così anche `Vetro` lo
/// legge senza giri di importazioni.
class VetroCorrente {
  const VetroCorrente._();

  /// 6, appena percettibile: il vetro è traslucido, la sfocatura è solo un
  /// velo da fermo. Il tablet è vecchio: 12 e 18 costavano troppo.
  static const double pieno = 6;
  static const double leggero = 0;

  static double sfocatura = pieno;

  static bool get leggeroAttivo => sfocatura == 0;
}
