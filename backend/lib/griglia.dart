import 'dart:convert';

/// Regole della griglia, da `FUNZIONI.md` §5: 4 colonne × 3 righe, dodici
/// slot, widget di 1, 2 o 4 tile, niente sovrapposizioni e niente doppioni.
const int colonne = 4;
const int righe = 3;
const int slotTotali = colonne * righe;

const Set<String> widgetAmmessi = {
  'orario',
  'meteo',
  'luci',
  'musica',
  'data',
  'temperatura',
  'titolo',
  'vuoto',
};

const Map<String, (int, int)> misure = {
  '1x1': (1, 1),
  '2x1': (2, 1),
  '1x2': (1, 2),
  '2x2': (2, 2),
};

class EsitoGriglia {
  const EsitoGriglia.ok(this.griglia) : errore = null;
  const EsitoGriglia.errore(this.errore) : griglia = null;

  final Map<String, Object?>? griglia;
  final String? errore;

  bool get valida => errore == null;
}

/// Controlla una griglia inviata dal telefono. Non cambia la versione: quella
/// la mette il backend.
EsitoGriglia validaGriglia(Object? corpo) {
  if (corpo is! Map) return const EsitoGriglia.errore('griglia non valida');
  final slot = corpo['slot'];
  if (slot is! List) return const EsitoGriglia.errore('slot mancanti');
  if (slot.isEmpty) {
    return EsitoGriglia.ok({'versione': 0, 'slot': <Object?>[]});
  }

  final occupate = <int>{};
  final usati = <String>{};
  final puliti = <Map<String, Object?>>[];

  for (var indice = 0; indice < slot.length; indice++) {
    final voce = slot[indice];
    if (voce is! Map) {
      return const EsitoGriglia.errore('voce della griglia non valida');
    }
    final numero = voce['slot'];
    final widget = voce['widget'];
    final dimensione = voce['dimensione'] ?? '1x1';
    if (numero is! num) {
      return const EsitoGriglia.errore('slot senza numero');
    }
    final posizione = numero.round();
    if (posizione < 1 || posizione > slotTotali) {
      return EsitoGriglia.errore('slot fuori griglia: $posizione');
    }
    if (widget is! String || !widgetAmmessi.contains(widget)) {
      return EsitoGriglia.errore('widget sconosciuto: $widget');
    }
    if (dimensione is! String || !misure.containsKey(dimensione)) {
      return EsitoGriglia.errore('dimensione sconosciuta: $dimensione');
    }
    if (widget != 'vuoto' && !usati.add(widget)) {
      return EsitoGriglia.errore('widget ripetuto: $widget');
    }
    final (larga, alta) = misure[dimensione]!;
    final colonna = (posizione - 1) % colonne;
    final riga = (posizione - 1) ~/ colonne;
    if (colonna + larga > colonne || riga + alta > righe) {
      return EsitoGriglia.errore('widget fuori griglia: $widget');
    }
    for (var rigaUsata = riga; rigaUsata < riga + alta; rigaUsata++) {
      for (var colonnaUsata = colonna;
          colonnaUsata < colonna + larga;
          colonnaUsata++) {
        final cella = rigaUsata * colonne + colonnaUsata + 1;
        if (!occupate.add(cella)) {
          return EsitoGriglia.errore('slot sovrapposti vicino a $cella');
        }
      }
    }
    puliti.add({
      'slot': posizione,
      'widget': widget,
      'dimensione': dimensione,
      'ordine': voce['ordine'] is num
          ? (voce['ordine']! as num).round()
          : indice + 1,
    });
  }

  return EsitoGriglia.ok({
    'versione': 0,
    'slot': puliti,
  });
}

/// Un testo di prova per i test: la griglia di partenza.
String grigliaDiProva() => jsonEncode({
  'versione': 1,
  'slot': [
    {'slot': 1, 'widget': 'orario', 'dimensione': '2x1'},
    {'slot': 3, 'widget': 'luci', 'dimensione': '2x2'},
    {'slot': 5, 'widget': 'meteo', 'dimensione': '1x2'},
  ],
});
