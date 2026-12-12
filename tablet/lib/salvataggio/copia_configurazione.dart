import 'dart:ui' show Color;

import '../dati_finti.dart';
import '../stato/modelli.dart';
import '../tema/font_corrente.dart';

/// La configurazione personale del tablet, da e verso JSON.
///
/// Contiene solo quello che uno sceglie: carattere, sfondo, tinta, vetro,
/// movimento, luminosità, orologio, griglia dei widget, volume. Ora, meteo e
/// luci no: arrivano dal backend a ogni avvio.
class CopiaConfigurazione {
  const CopiaConfigurazione._();

  /// Cambia quando cambia il formato: le copie di una versione vecchia si
  /// leggono lo stesso, campo per campo.
  static const int versione = 1;

  static const List<String> _widgetNoti = [
    'orario',
    'meteo',
    'luci',
    'musica',
    'data',
    'temperatura',
    'titolo',
    'vuoto',
  ];

  static const List<String> _dimensioniNote = ['1x1', '2x1', '1x2', '2x2'];

  static Map<String, dynamic> esporta(StatoSchermo dati) {
    final a = dati.aspetto;
    final o = dati.orologio;
    return {
      'versione': versione,
      'famiglia': dati.famiglia,
      'disposizione': dati.disposizione,
      'aspetto': {
        'nomeSfondo': a.nomeSfondo,
        'tinta': a.tinta,
        'intensitaTinta': a.intensitaTinta,
        'vetroLeggero': a.vetroLeggero,
        'riduciMovimento': a.riduciMovimento,
        'luminosita': a.luminosita,
      },
      'orologio': {
        'dimensione': o.dimensione,
        'peso': o.peso,
        'colore': o.colore.toARGB32(),
        'allineamento': o.allineamento,
        'famiglia': o.famiglia,
        'formato': o.formato.name,
        'ore24': o.ore24,
        'centroX': o.centroX,
        'centroY': o.centroY,
        'scala': o.scala,
      },
      'griglia': [
        for (final v in dati.griglia.voci)
          {
            'slot': v.slot,
            'widget': v.widget,
            'dimensione': v.dimensione,
            'titolo': v.titolo,
          },
      ],
      'volume': dati.musica.volume,
    };
  }

  /// Applica una copia sopra `base`. Ogni campo si controlla da solo: un
  /// valore rovinato usa quello di `base`, senza buttare il resto.
  static StatoSchermo importa(Map<String, dynamic> json, StatoSchermo base) {
    final a = _mappa(json['aspetto']);
    final o = _mappa(json['orologio']);

    final baseAspetto = base.aspetto;
    final luminosita = _intero(a['luminosita'], baseAspetto.luminosita, 10, 100);
    final sfondo = _scelta(
      a['nomeSfondo'],
      DatiFinti.sfondi,
      baseAspetto.nomeSfondo,
    );
    final tinta = _scelta(a['tinta'], DatiFinti.tinte, baseAspetto.tinta);

    final aspetto = baseAspetto.copyWith(
      nomeSfondo: sfondo,
      tinta: tinta,
      intensitaTinta: _intero(
        a['intensitaTinta'],
        baseAspetto.intensitaTinta,
        0,
        60,
      ),
      vetroLeggero: _booleano(a['vetroLeggero'], baseAspetto.vetroLeggero),
      riduciMovimento: _booleano(
        a['riduciMovimento'],
        baseAspetto.riduciMovimento,
      ),
      luminosita: luminosita,
    );

    final baseOrologio = base.orologio;
    final orologio = baseOrologio.copyWith(
      dimensione: _decimale(
        o['dimensione'],
        baseOrologio.dimensione,
        64,
        176,
      ),
      peso: _intero(o['peso'], baseOrologio.peso, 100, 700),
      colore: _colore(o['colore'], baseOrologio.colore),
      allineamento: _scelta(
        o['allineamento'],
        const ['centro', 'sinistra'],
        baseOrologio.allineamento,
      ),
      famiglia: _testo(o['famiglia'], baseOrologio.famiglia),
      formato: _formato(o['formato'], baseOrologio.formato),
      ore24: _booleano(o['ore24'], baseOrologio.ore24),
      centroX: _decimale(o['centroX'], baseOrologio.centroX, 0, 1280),
      centroY: _decimale(o['centroY'], baseOrologio.centroY, 0, 800),
      scala: _decimale(o['scala'], baseOrologio.scala, 0.6, 2),
    );

    final griglia = _griglia(json['griglia'], base.griglia);

    return base.copyWith(
      famiglia: _scelta(json['famiglia'], FontCorrente.nomi, base.famiglia),
      disposizione: _scelta(
        json['disposizione'],
        PresetGriglia.nomi,
        base.disposizione,
      ),
      aspetto: aspetto,
      orologio: orologio,
      griglia: griglia,
      musica: base.musica.copyWith(
        volume: _intero(json['volume'], base.musica.volume, 0, 100),
      ),
    );
  }

  static Griglia _griglia(Object? valore, Griglia base) {
    if (valore is! List) return base;
    final voci = <VoceGriglia>[];
    final occupati = <int>{};
    for (final voce in valore) {
      final m = _mappa(voce);
      final slot = m['slot'];
      final widget = m['widget'];
      final dimensione = m['dimensione'];
      if (slot is! int || slot < 1 || slot > 12) continue;
      if (!_widgetNoti.contains(widget)) continue;
      if (!_dimensioniNote.contains(dimensione)) continue;
      final nuova = VoceGriglia(
        slot: slot,
        widget: widget as String,
        dimensione: dimensione as String,
        titolo: _testo(m['titolo'], null),
      );
      final celle = <int>[];
      var dentro = true;
      for (var r = 0; r < nuova.righe; r++) {
        for (var c = 0; c < nuova.colonne; c++) {
          final colonna = nuova.colonna + c;
          final riga = nuova.riga + r;
          if (colonna > 3 || riga > 2) dentro = false;
          celle.add(riga * 4 + colonna + 1);
        }
      }
      if (!dentro) continue;
      if (celle.any(occupati.contains)) continue;
      occupati.addAll(celle);
      voci.add(nuova);
    }
    if (voci.isEmpty) return base;
    return Griglia(versione: base.versione + 1, voci: voci);
  }

  static Map<String, dynamic> _mappa(Object? valore) {
    if (valore is Map) {
      return {
        for (final e in valore.entries) '${e.key}': e.value,
      };
    }
    return const {};
  }

  static String _scelta(Object? valore, List<String> ammessi, String base) {
    if (valore is String && ammessi.contains(valore)) return valore;
    return base;
  }

  static String _testo(Object? valore, String? base) {
    return valore is String ? valore : (base ?? '');
  }

  static bool _booleano(Object? valore, bool base) {
    return valore is bool ? valore : base;
  }

  static int _intero(Object? valore, int base, int min, int max) {
    final n = valore is num ? valore.round() : null;
    if (n == null) return base;
    return n.clamp(min, max).toInt();
  }

  static double _decimale(Object? valore, double base, double min, double max) {
    final n = valore is num ? valore.toDouble() : null;
    if (n == null || n.isNaN || n.isInfinite) return base;
    return n.clamp(min, max).toDouble();
  }

  static Color _colore(Object? valore, Color base) {
    if (valore is int) return Color(valore);
    return base;
  }

  static FormatoOrologio _formato(Object? valore, FormatoOrologio base) {
    if (valore is String) {
      for (final f in FormatoOrologio.tutti) {
        if (f.name == valore) return f;
      }
    }
    return base;
  }
}
