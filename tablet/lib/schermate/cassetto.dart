import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../sistema/cassetto_sistema.dart';
import '../tema/misure.dart';
import '../versione.dart';
import '../vetro/comparsa.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/tocco.dart';
import '../vetro/vetro.dart';
import '../widget/dettaglio_luci.dart';
import '../widget/dettaglio_meteo.dart';

/// La tendina delle app, dallo scorrimento verso l'alto.
///
/// In alto le app di LumenOS (meteo, luci, orologio, impostazioni), in basso
/// una **cartella separata** con le app di Android: il tablet è un launcher,
/// quindi servono anche quelle. Le app della cartella passano dal canale
/// `MainActivity.kt`, non da una libreria in più.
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
  /// Che cosa è aperto sopra la tendina: `null`, `meteo` o `luci`.
  String? _dettaglio;

  void _apri(String dettaglio) => setState(() => _dettaglio = dettaglio);

  void _chiudiDettaglio() => setState(() => _dettaglio = null);

  @override
  Widget build(BuildContext context) {
    final dati = widget.dati;

    return Scaffold(
      backgroundColor: Colori.base,
      body: DecoratedBox(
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
                  const SizedBox(height: 26),
                  Text(
                    'App di LumenOS',
                    style: Testi.didascalia(Colori.testo40),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _AppTile(
                        icona: Icons.cloud_outlined,
                        nome: 'Meteo',
                        nota: 'Cielo e temperature',
                        onTocco: () => _apri('meteo'),
                      ),
                      const SizedBox(width: Misure.canalino),
                      _AppTile(
                        icona: Icons.lightbulb_outline,
                        nome: 'Luci',
                        nota: 'Le tre lampade',
                        onTocco: () => _apri('luci'),
                      ),
                      const SizedBox(width: Misure.canalino),
                      _AppTile(
                        icona: Icons.schedule,
                        nome: 'Orologio',
                        nota: 'Formato e carattere',
                        onTocco: () => widget.onImpostazioni(1),
                      ),
                      const SizedBox(width: Misure.canalino),
                      _AppTile(
                        icona: Icons.tune,
                        nome: 'Impostazioni',
                        nota: 'Aspetto, Home, sistema',
                        onTocco: () => widget.onImpostazioni(0),
                      ),
                    ],
                  ),
                  const SizedBox(height: Misure.canalino),
                  SizedBox(
                    height: 168,
                    child: _Cartella(
                      accese: dati.luci.singole.where((l) => l.acceso).length,
                      onVaiLuci: () => widget.onVaiPagina(2),
                    ),
                  ),
                ],
              ),
            ),
            if (_dettaglio != null) _costruisciDettaglio(dati),
          ],
        ),
      ),
    );
  }

  Widget _costruisciDettaglio(StatoSchermo dati) {
    final meteo = _dettaglio == 'meteo';
    // Le schede hanno la misura di un numero intero di tile, come i widget.
    const larghezza = Misure.slotL * 3 + Misure.canalino * 2;
    final altezza = meteo
        ? Misure.slotA * 3 + Misure.canalino * 2
        : Misure.slotA * 2 + Misure.canalino;

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _chiudiDettaglio,
          child: const ColoredBox(color: Color(0x99000000)),
        ),
        Center(
          child: SizedBox(
            width: larghezza,
            height: altezza,
            child: Vetro(
              raggio: Raggi.blocco,
              opaco: true,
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
                            etichetta: 'Chiudi',
                            onTocco: _chiudiDettaglio,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              meteo ? 'Meteo' : 'Luci',
                              style: Testi.etichetta(Colori.testo92)
                                  .copyWith(height: 1.1),
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      child: meteo
                          ? DettaglioMeteo(dati: dati)
                          : DettaglioLuci(dati: dati),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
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
      width: Misure.slotL,
      height: Misure.slotA,
      child: Comparsa(
        child: Vetro(
          raggio: Raggi.pannello,
          child: Tocco(
            etichetta: 'Apri $nome',
            onTocco: onTocco,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icona, size: 44, color: Colori.testo64),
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
  const _Cartella({required this.accese, required this.onVaiLuci});

  final int accese;

  /// Resta per la riga di stato: quante luci sono accese adesso.
  final VoidCallback onVaiLuci;

  @override
  Widget build(BuildContext context) {
    const app = <(String, String)>[
      ('Impostazioni Android', 'impostazioni'),
      ('Wi-Fi', 'wifi'),
      ('Schermo', 'display'),
      ('Info tablet', 'info'),
    ];

    return Comparsa(
      indice: 1,
      child: Vetro(
        raggio: Raggi.pannello,
        opaco: true,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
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
                    '$accese di 3 luci accese',
                    style: Testi.didascalia(Colori.testo32),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final (nome, chiave) in app)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _PillolaApp(
                        nome: nome,
                        onTocco: () => SistemaAndroid.apri(chiave),
                      ),
                    ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      'Il tablet è un launcher',
                      style: Testi.didascalia(Colori.testo32),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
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
