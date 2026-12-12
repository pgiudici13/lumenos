import 'package:flutter/material.dart';

import '../stato/stato.dart';
import 'widget_luci.dart';
import 'widget_meteo.dart';
import 'widget_musica.dart';
import 'widget_orario.dart';
import 'widget_semplici.dart';

/// Costruisce il widget richiesto dalla griglia, alla dimensione dello slot.
/// Un nome sconosciuto non rompe niente: si disegna il vuoto.
Widget costruisciWidget(VoceGriglia voce, StatoSchermo dati, Size dimensione) {
  final compatto = dimensione.height < 260;

  switch (voce.widget) {
    case 'orario':
      return WidgetOrario(dati: dati, compatto: compatto);
    case 'meteo':
      return WidgetMeteo(meteo: dati.meteo, compatto: compatto);
    case 'luci':
      return WidgetLuci(luci: dati.luci);
    case 'musica':
      return WidgetMusica(musica: dati.musica);
    case 'data':
      return const WidgetData();
    case 'temperatura':
      return WidgetTemperatura(meteo: dati.meteo, luogo: dati.luogo);
    case 'titolo':
      return WidgetTitolo(testo: voce.titolo ?? 'LumenOS');
    case 'vuoto':
      return const WidgetVuoto();
    default:
      return const SizedBox.shrink();
  }
}
