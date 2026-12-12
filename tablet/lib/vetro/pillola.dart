import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/font_corrente.dart';
import '../tema/misure.dart';
import 'tocco.dart';

/// Scelta compatta di un'opzione: altezza 48, raggio 14. Accesa = ambra su
/// fondo al 14 %; spenta = solo contorno di 1 px al 18 %, come da guida.
class Pillola extends StatelessWidget {
  const Pillola({
    super.key,
    required this.testo,
    required this.attivo,
    required this.onTocco,
    this.icona,
    this.famiglia,
  });

  final String testo;
  final bool attivo;
  final VoidCallback onTocco;
  final IconData? icona;

  /// Carattere in cui scrivere il testo: per il selettore dei caratteri, dove
  /// ogni pillola si mostra nel carattere che sceglie.
  final String? famiglia;

  @override
  Widget build(BuildContext context) {
    return Tocco(
      onTocco: onTocco,
      etichetta: testo,
      child: AnimatedContainer(
        duration: Stato().anim(Misure.stato),
        curve: CurveMovimento.uscita,
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: attivo ? Colori.accesaFondo : Colori.vetroPiccolo,
          borderRadius: BorderRadius.circular(Raggi.chip),
          border: Border.all(
            color: attivo ? Colori.accesaBordo : Colori.bordo,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icona != null) ...[
              Icon(
                icona,
                size: 20,
                color: attivo ? Colori.accesa : Colori.testo64,
              ),
              const SizedBox(width: 8),
            ],
            Text(
              testo,
              style: Testi.didascalia(attivo ? Colori.accesa : Colori.testo64)
                  .copyWith(
                fontFamily: famiglia,
                fontSize: famiglia == null ? null : 24,
                letterSpacing: famiglia == null ? null : 0,
                fontVariations: famiglia != null && FontCorrente.eVariabile(famiglia!)
                    ? const [FontVariation('wght', 400)]
                    : null,
              ),
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}
