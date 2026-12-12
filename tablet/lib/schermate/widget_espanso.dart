import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/vetro.dart';
import '../widget/dettaglio_luci.dart';
import '../widget/dettaglio_meteo.dart';
import '../widget/widget_aperto.dart';

/// Nome del widget, per l'intestazione della vista grande.
String nomeWidget(String widget) {
  switch (widget) {
    case 'orario':
      return 'Orario';
    case 'meteo':
      return 'Meteo';
    case 'luci':
      return 'Luci';
    case 'musica':
      return 'Musica';
    case 'data':
      return 'Data';
    case 'temperatura':
      return 'Temperatura';
    case 'titolo':
      return 'Titolo';
    default:
      return 'Widget';
  }
}

/// Che cosa sa fare il widget aperto, in una riga.
String descrizioneWidget(String widget) {
  switch (widget) {
    case 'orario':
      return 'Ora, data e luogo';
    case 'meteo':
      return 'Cielo, temperature e vento';
    case 'luci':
      return 'Le tre lampade, una per una';
    case 'musica':
      return 'Brano, copertina e comandi';
    case 'data':
      return 'Il giorno di oggi';
    case 'temperatura':
      return 'Solo i gradi, da lontano';
    case 'titolo':
      return 'Testo libero';
    default:
      return '';
  }
}

/// Un widget aperto: si apre con la X in alto a sinistra, ma **non** sempre a
/// tutto schermo. Ogni widget ha la sua misura, quella che serve al suo
/// contenuto, e una veste sua: niente pannello di griglia tirato per i bordi.
class WidgetEspanso extends StatelessWidget {
  const WidgetEspanso({
    super.key,
    required this.voce,
    required this.dati,
    required this.onChiudi,
    this.sfocatura = false,
  });

  final VoceGriglia voce;
  final StatoSchermo dati;
  final VoidCallback onChiudi;

  /// Vero solo quando la scheda è ferma nella sua posizione finale: fino ad
  /// allora il vetro resta traslucido e basta.
  final bool sfocatura;

  /// Misura di un gruppo di tile, canali compresi.
  static Size _tiles(int colonne, int righe) => Size(
        Misure.slotL * colonne + Misure.canalino * (colonne - 1),
        Misure.slotA * righe + Misure.canalino * (righe - 1),
      );

  /// La scheda aperta è sempre un numero intero di tile: niente mezze misure.
  /// Sta qui, statica, perché anche l'animazione di apertura ha bisogno di
  /// sapere dove la scheda va a finire.
  static Size misuraPer(VoceGriglia voce) {
    switch (voce.widget) {
      case 'meteo':
        return _tiles(3, 3);
      case 'luci':
      case 'orario':
      case 'musica':
        return _tiles(3, 2);
      default:
        return _tiles(2, 2);
    }
  }

  Size get _misura => misuraPer(voce);

  @override
  Widget build(BuildContext context) {
    final misura = _misura;

    return Center(
      child: SizedBox(
        width: misura.width,
        height: misura.height,
        child: Vetro(
          raggio: Raggi.blocco,
          opaco: true,
          senzaSfocatura: !sfocatura,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 20, 26, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 72,
                  child: Row(
                    children: [
                      PulsanteTondo(
                        icona: Icons.close,
                        diametro: 48,
                        etichetta: 'Chiudi il widget',
                        onTocco: onChiudi,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              nomeWidget(voce.widget),
                              style: Testi.etichetta(Colori.testo92)
                                  .copyWith(height: 1.1),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              descrizioneWidget(voce.widget),
                              style: Testi.didascalia(Colori.testo32),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Expanded(child: _contenuto()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenuto() {
    // Meteo e luci hanno un dettaglio loro, ricco: si disegnano alla misura
    // vera della scheda.
    if (voce.widget == 'meteo') return DettaglioMeteo(dati: dati);
    if (voce.widget == 'luci') return DettaglioLuci(dati: dati);

    // Gli altri hanno una veste da aperto, non il pannello della griglia
    // ingrandito.
    return costruisciAperto(voce, dati);
  }
}
