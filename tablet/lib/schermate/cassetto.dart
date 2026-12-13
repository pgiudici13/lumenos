import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../sistema/cassetto_sistema.dart';
import '../tema/misure.dart';
import '../versione.dart';
import '../vetro/comparsa.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/tocco.dart';
import '../vetro/vetro.dart';
import '../widget/dettaglio_meteo.dart';
import 'bridge.dart';
import 'videosorveglianza.dart';

/// La tendina delle app, dallo scorrimento verso l'alto.
///
/// In alto le app di LumenOS (meteo, luci, bridge, videosorveglianza,
/// orologio, impostazioni),
/// in basso una **cartella separata** con le app di Android: il tablet è un
/// launcher, quindi servono anche quelle. Le app della cartella passano dal
/// canale `MainActivity.kt`, non da una libreria in più.
///
/// Le app di LumenOS si aprono **a tutto schermo**, non come schede delle
/// dimensioni di un widget. Un trascinamento verso il basso chiude la pagina
/// aperta; un altro chiude la tendina e torna alla Home.
class CassettoApp extends StatefulWidget {
  const CassettoApp({
    super.key,
    required this.dati,
    required this.onChiudi,
    required this.onImpostazioni,
    required this.onVaiPagina,
  });

  final StatoSchermo dati;

  final VoidCallback onChiudi;

  /// Apre le impostazioni di LumenOS sulla sezione scelta.
  final ValueChanged<int> onImpostazioni;

  /// Porta la pagina principale a un altro indice: 1 widget, 2 luci.
  final ValueChanged<int> onVaiPagina;

  @override
  State<CassettoApp> createState() => _CassettoAppState();
}

class _CassettoAppState extends State<CassettoApp> {
  /// Che cosa è aperto sopra la tendina: `null`, `meteo` o `bridge`.
  String? _dettaglio;

  /// Quanto è stato trascinato verso il basso: sopra la soglia, si chiude.
  /// Si contano i movimenti grezzi del dito (`Listener`), non il gesto: così
  /// funziona anche se il trascinamento parte sopra una tile.
  double _trascinato = 0;
  double _ultimoY = 0;

  void _apri(String dettaglio) {
    _trascinato = 0;
    setState(() => _dettaglio = dettaglio);
  }

  void _chiudiDettaglio() {
    _trascinato = 0;
    setState(() => _dettaglio = null);
  }

  void _giu(PointerDownEvent evento) {
    _trascinato = 0;
    _ultimoY = evento.position.dy;
  }

  void _muovi(PointerMoveEvent evento) {
    final dy = evento.position.dy - _ultimoY;
    _ultimoY = evento.position.dy;
    if (dy > 0) _trascinato += dy;
  }

  void _su(PointerUpEvent evento) {
    final giu = _trascinato > 90;
    _trascinato = 0;
    if (!giu) return;
    if (_dettaglio != null) {
      _chiudiDettaglio();
    } else {
      widget.onChiudi();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dati = widget.dati;

    return Scaffold(
      backgroundColor: Colori.base,
      body: Listener(
        onPointerDown: _giu,
        onPointerMove: _muovi,
        onPointerUp: _su,
        onPointerCancel: (_) => _trascinato = 0,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colori.base,
            gradient: RadialGradient(
              center: Alignment(-0.8, -0.9),
              radius: 1.5,
              colors: [Color(0xFF12203A), Colori.base],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Misure.margine,
                  32,
                  Misure.margine,
                  24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Intestazione(onChiudi: widget.onChiudi),
                    const SizedBox(height: 22),
                    Text(
                      'App di LumenOS',
                      style: Testi.didascalia(Colori.testo40),
                    ),
                    const SizedBox(height: 10),
                    // Due righe da tre: con sei tile in una riga i nomi
                    // («Videosorveglianza», «Impostazioni») si troncano.
                    Row(
                      children: [
                        Expanded(
                          child: _AppTile(
                            icona: Icons.cloud_outlined,
                            nome: 'Meteo',
                            nota: 'Cielo, vento, alba',
                            onTocco: () => _apri('meteo'),
                          ),
                        ),
                        const SizedBox(width: Misure.canalino),
                        Expanded(
                          child: _AppTile(
                            icona: Icons.lightbulb_outline,
                            nome: 'Luci',
                            nota: 'Gruppo e singole',
                            onTocco: () => widget.onVaiPagina(2),
                          ),
                        ),
                        const SizedBox(width: Misure.canalino),
                        Expanded(
                          child: _AppTile(
                            icona: Icons.router_outlined,
                            nome: 'Bridge Hue',
                            nota: 'Indirizzo e accesso',
                            onTocco: () => _apri('bridge'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Misure.canalino),
                    Row(
                      children: [
                        Expanded(
                          child: _AppTile(
                            icona: Icons.videocam_outlined,
                            nome: 'Videosorveglianza',
                            nota: 'Fotocamera frontale',
                            onTocco: () => _apri('videosorveglianza'),
                          ),
                        ),
                        const SizedBox(width: Misure.canalino),
                        Expanded(
                          child: _AppTile(
                            icona: Icons.schedule,
                            nome: 'Orologio',
                            nota: 'Formato e carattere',
                            onTocco: () => widget.onImpostazioni(1),
                          ),
                        ),
                        const SizedBox(width: Misure.canalino),
                        Expanded(
                          child: _AppTile(
                            icona: Icons.tune,
                            nome: 'Impostazioni',
                            nota: 'Aspetto, Home, sistema',
                            onTocco: () => widget.onImpostazioni(0),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Misure.canalino),
                    SizedBox(
                      height: 150,
                      child: _Cartella(
                        accese:
                            dati.luci.singole.where((l) => l.acceso).length,
                        totale: dati.luci.singole.length,
                      ),
                    ),
                    const Spacer(),
                    Center(
                      child: Text(
                        'Trascina verso il basso per tornare alla Home',
                        style: Testi.didascalia(Colori.testo32),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
              if (_dettaglio != null) _costruisciDettaglio(dati),
            ],
          ),
        ),
      ),
    );
  }

  Widget _costruisciDettaglio(StatoSchermo dati) {
    if (_dettaglio == 'videosorveglianza') {
      return Positioned.fill(
        child: VideosorveglianzaPagina(dati: dati, onChiudi: _chiudiDettaglio),
      );
    }
    if (_dettaglio == 'bridge') {
      return Positioned.fill(
        child: BridgePagina(dati: dati, onChiudi: _chiudiDettaglio),
      );
    }

    return Positioned.fill(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colori.base,
          gradient: RadialGradient(
            center: Alignment(-0.7, -0.9),
            radius: 1.4,
            colors: [Color(0xFF12203A), Colori.base],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Misure.margine,
            28,
            Misure.margine,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 64,
                child: Row(
                  children: [
                    PulsanteTondo(
                      icona: Icons.arrow_downward,
                      diametro: 52,
                      etichetta: 'Torna alle app',
                      onTocco: _chiudiDettaglio,
                    ),
                    const SizedBox(width: 20),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Meteo',
                          style: Testi.numero(44, colore: Colori.testo92)
                              .copyWith(fontWeight: FontWeight.w300),
                          maxLines: 1,
                        ),
                        Text(
                          '${dati.luogo} · dal backend, ogni 12 minuti',
                          style: Testi.didascalia(Colori.testo40),
                          maxLines: 1,
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      'Trascina in basso per chiudere',
                      style: Testi.didascalia(Colori.testo32),
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: Comparsa(child: DettaglioMeteo(dati: dati)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Intestazione extends StatelessWidget {
  const _Intestazione({required this.onChiudi});

  final VoidCallback onChiudi;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          Text(
            'LumenOS',
            style: Testi.numero(52, colore: Colori.testo92).copyWith(
              fontWeight: FontWeight.w300,
            ),
            maxLines: 1,
          ),
          const SizedBox(width: 14),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              versioneLumenOS,
              style: Testi.didascalia(Colori.accesa),
              maxLines: 1,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              'Tutte le app, in un posto',
              style: Testi.didascalia(Colori.testo32),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 20),
          PulsanteTondo(
            icona: Icons.close,
            diametro: 52,
            etichetta: 'Chiudi le app',
            onTocco: onChiudi,
          ),
        ],
      ),
    );
  }
}

/// Una tile della tendina: icona, nome, una riga di nota.
class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.icona,
    required this.nome,
    required this.nota,
    required this.onTocco,
  });

  final IconData icona;
  final String nome;
  final String nota;
  final VoidCallback onTocco;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: Comparsa(
        child: Vetro(
          raggio: Raggi.pannello,
          child: Tocco(
            etichetta: 'Apri $nome',
            onTocco: onTocco,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icona, size: 40, color: Colori.testo64),
                  const Spacer(),
                  Text(
                    nome,
                    style: Testi.etichetta(Colori.testo92),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    nota,
                    style: Testi.didascalia(Colori.testo32),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La cartella delle app di Android: separata, con il suo pannello.
class _Cartella extends StatelessWidget {
  const _Cartella({required this.accese, required this.totale});

  final int accese;
  final int totale;

  @override
  Widget build(BuildContext context) {
    const app = <(String, String)>[
      ('Impostazioni Android', 'impostazioni'),
      ('Wi-Fi', 'wifi'),
      ('Schermo', 'display'),
      ('Info', 'info'),
    ];

    return Comparsa(
      indice: 1,
      child: Vetro(
        raggio: Raggi.pannello,
        opaco: true,
                  child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.folder_open,
                    size: 22,
                    color: Colori.testo40,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Cartella · Altre app',
                    style: Testi.didascalia(Colori.testo40),
                  ),
                  const Spacer(),
                  Text(
                    '$accese di $totale accese',
                    style: Testi.didascalia(Colori.testo32),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (nome, chiave) in app)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: _PillolaApp(
                          nome: nome,
                          onTocco: () => SistemaAndroid.apri(chiave),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillolaApp extends StatelessWidget {
  const _PillolaApp({required this.nome, required this.onTocco});

  final String nome;
  final VoidCallback onTocco;

  @override
  Widget build(BuildContext context) {
    return Tocco(
      etichetta: 'Apri $nome',
      onTocco: onTocco,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          color: Colori.vetroPiccolo,
          borderRadius: BorderRadius.circular(Raggi.chip),
          border: Border.all(color: Colori.bordo),
        ),
        child: Center(
          child: Text(
            nome,
            style: Testi.didascalia(Colori.testo64),
            maxLines: 1,
          ),
        ),
      ),
    );
  }
}
