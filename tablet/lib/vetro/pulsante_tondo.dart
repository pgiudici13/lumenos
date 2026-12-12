import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';
import 'tocco.dart';

/// Pulsante tondo: interruttore di un gruppo o comando della musica.
/// Acceso = ambra desaturata su fondo al 14 %; spento = bianco al 32 %.
class PulsanteTondo extends StatelessWidget {
  const PulsanteTondo({
    super.key,
    required this.icona,
    required this.onTocco,
    this.attivo = false,
    this.diametro = Misure.tocco,
    this.etichetta,
  });

  final IconData icona;
  final VoidCallback? onTocco;
  final bool attivo;
  final double diametro;
  final String? etichetta;

  @override
  Widget build(BuildContext context) {
    return Tocco(
      onTocco: onTocco,
      etichetta: etichetta,
      child: AnimatedContainer(
        duration: Stato().anim(Misure.stato),
        curve: CurveMovimento.uscita,
        width: diametro,
        height: diametro,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: attivo ? Colori.accesaFondo : Colori.vetroPiccolo,
          border: Border.all(
            color: attivo ? Colori.accesaBordo : Colori.bordo,
            width: 1,
          ),
        ),
        child: Icon(
          icona,
          size: diametro * 0.42,
          color: attivo ? Colori.accesa : Colori.spenta,
        ),
      ),
    );
  }
}
