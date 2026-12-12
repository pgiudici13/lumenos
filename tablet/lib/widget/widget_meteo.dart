import 'package:flutter/material.dart';

import '../formati.dart';
import '../stato/stato.dart';
import '../tema/misure.dart';

/// Icone del meteo: otto disegni monocromi, nessuna emoji, da `DESIGN.md`.
const Map<IconaMeteo, IconData> iconeMeteo = {
  IconaMeteo.sereno: Icons.wb_sunny_outlined,
  IconaMeteo.pocoNuvoloso: Icons.cloud_queue,
  IconaMeteo.nuvoloso: Icons.cloud_outlined,
  IconaMeteo.nebbia: Icons.blur_on,
  IconaMeteo.pioggia: Icons.water_drop_outlined,
  IconaMeteo.rovesci: Icons.grain,
  IconaMeteo.neve: Icons.ac_unit,
  IconaMeteo.temporale: Icons.flash_on,
};

const Map<IconaMeteo, String> nomiMeteo = {
  IconaMeteo.sereno: 'Sereno',
  IconaMeteo.pocoNuvoloso: 'Poco nuvoloso',
  IconaMeteo.nuvoloso: 'Nuvoloso',
  IconaMeteo.nebbia: 'Nebbia',
  IconaMeteo.pioggia: 'Pioggia',
  IconaMeteo.rovesci: 'Rovesci',
  IconaMeteo.neve: 'Neve',
  IconaMeteo.temporale: 'Temporale',
};

/// Widget "meteo": icona, temperatura, condizione, min/max e vento.
class WidgetMeteo extends StatelessWidget {
  const WidgetMeteo({
    super.key,
    required this.meteo,
    this.compatto = false,
  });

  final Meteo meteo;
  final bool compatto;

  @override
  Widget build(BuildContext context) {
    final icona = iconeMeteo[meteo.icona] ?? Icons.cloud_outlined;
    final condizione = nomiMeteo[meteo.icona] ?? '—';

    if (compatto) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icona, size: 40, color: Colori.testo64),
          const SizedBox(width: 12),
          Text(gradi(meteo.temperatura), style: Testi.numero(56)),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icona, size: 72, color: Colori.testo64),
        const SizedBox(height: 12),
        // Il numero sta subito sotto l'icona; lo spazio che avanza va in fondo,
        // così le righe piccole restano ancorate al bordo basso.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(gradi(meteo.temperatura), style: Testi.numero(88)),
        ),
        const Spacer(),
        Text(
          condizione,
          style: Testi.etichetta(Colori.testo64),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          minMax(meteo.min, meteo.max),
          style: Testi.didascalia(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          meteo.valido ? vento(meteo.vento) : 'aggiornato ${meteo.aggiornato}',
          style: Testi.didascalia(Colori.testo32),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
