import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';
import '../vetro/barra_tocco.dart';
import '../vetro/comparsa.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/tocco.dart';
import '../vetro/vetro.dart';
import 'bridge.dart';

/// Pagina Luci.
///
/// Le tre lampade si comandano **insieme**: un pulsante accende e spegne
/// tutte, la barra dà a tutte la stessa luminosità, i pallini la stessa tinta.
/// Le singole luci stanno in un sotto-menu ("Ogni luce"), che si apre qui
/// sopra e si chiude con la X: la pagina resta pulita.
///
/// Le misure partono da `Misure.passoX` e `Misure.passoY`, quindi le tile
/// combaciano con quelle della griglia widget.
class LuciPage extends StatefulWidget {
  const LuciPage({super.key, required this.dati});

  final StatoSchermo dati;

  @override
  State<LuciPage> createState() => _LuciPageState();
}

class _LuciPageState extends State<LuciPage> {
  static const List<String> colori = [
    'caldo',
    'bianco',
    'arancio',
    'blu',
    'rosa',
    'verde',
  ];

  bool _individuali = false;

  @override
  Widget build(BuildContext context) {
    final luci = widget.dati.luci;
    const rigaLuci = Misure.corpoInizio + Misure.passoY * 2;

    return Stack(
      children: [
        Positioned(
          left: Misure.margine,
          top: Misure.corpoInizio,
          width: Misure.contenutoL,
          height: Misure.slotA * 2 + Misure.canalino,
          child: Comparsa(child: _PannelloGruppo(luci: luci)),
        ),
        // Le singole luci non stanno più qui: c'è la tile che le apre.
        Positioned(
          left: Misure.margine,
          top: rigaLuci,
          width: Misure.slotL * 2 + Misure.canalino,
          height: Misure.slotA,
          child: Comparsa(
            indice: 1,
            child: _TileIndividuali(
              luci: luci,
              onApri: () => setState(() => _individuali = true),
            ),
          ),
        ),
        Positioned(
          left: Misure.margine + 2 * Misure.passoX,
          top: rigaLuci,
          width: Misure.slotL,
          height: Misure.slotA,
          child: Comparsa(
            indice: 2,
            child: _TileColore(
              luci: luci,
              colori: colori,
              onColore: _impostaColoreTutte,
            ),
          ),
        ),
        Positioned(
          left: Misure.margine + 3 * Misure.passoX,
          top: rigaLuci,
          width: Misure.slotL,
          height: Misure.slotA,
          child: Comparsa(
            indice: 3,
            child: _BridgeTile(
              luci: luci,
              onApri: _apriBridge,
            ),
          ),
        ),
        if (_individuali) _costruisciIndividuali(luci),
      ],
    );
  }

  /// Il bridge si apre come pagina intera sopra tutto: la route copre anche
  /// l'intestazione della pagina Luci, quindi non resta niente sotto.
  void _apriBridge() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: Stato().anim(const Duration(milliseconds: 260)),
        pageBuilder: (context, animazione, secondaria) =>
            BridgePagina(dati: widget.dati),
      ),
    );
  }

  void _impostaColoreTutte(String colore) {
    Stato().impostaColoreTutte(colore);
  }

  Widget _costruisciIndividuali(Luci luci) {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _individuali = false),
            child: const ColoredBox(color: Color(0x99000000)),
          ),
          Center(
            child: SizedBox(
              width: 1010,
              height: 470,
              child: Vetro(
                raggio: Raggi.blocco,
                opaco: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 22, 28, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 64,
                        child: Row(
                          children: [
                            PulsanteTondo(
                              icona: Icons.close,
                              diametro: 48,
                              etichetta: 'Chiudi le singole luci',
                              onTocco: () =>
                                  setState(() => _individuali = false),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Ogni luce',
                                    style: Testi.etichetta(Colori.testo92)
                                        .copyWith(height: 1.1),
                                    maxLines: 1,
                                  ),
                                  Text(
                                    'Luminosità e colore, lampada per lampada',
                                    style: Testi.didascalia(Colori.testo32),
                                    maxLines: 1,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Separatore(),
                      for (final luce in luci.singole)
                        Expanded(
                          child: _RigaLuce(
                            luce: luce,
                            colori: colori,
                            bridge: luci.collegato,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gruppo: pulsante grande, stato e barra unica. Tutte e tre insieme.
class _PannelloGruppo extends StatelessWidget {
  const _PannelloGruppo({required this.luci});

  final Luci luci;

  @override
  Widget build(BuildContext context) {
    final accese = luci.singole.where((l) => l.acceso).length;
    final uguali =
        luci.singole.map((l) => l.luminosita).toSet().length == 1;

    return Vetro(
      raggio: Raggi.pannello,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Row(
          children: [
            PulsanteTondo(
              icona: luci.acceso ? Icons.lightbulb : Icons.lightbulb_outline,
              attivo: luci.acceso,
              diametro: 140,
              etichetta: luci.acceso ? 'Spegni le luci' : 'Accendi le luci',
              onTocco: () => Stato().impostaGruppo(acceso: !luci.acceso),
            ),
            const SizedBox(width: 28),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Luci della stanza',
                    style: Testi.didascalia(Colori.testo40),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    luci.acceso ? 'Accese' : 'Spente',
                    style: Testi.titolo(Colori.testo92),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    uguali
                        ? 'Tutte insieme · $accese di ${luci.singole.length} · ${luci.luminosita} %'
                        : 'Diverse fra loro · $accese di ${luci.singole.length}',
                    style: Testi.didascalia(Colori.testo64),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (!luci.collegato) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Bridge scollegato: nessun comando',
                      style: Testi.didascalia(Colori.rosso),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 24),
            SizedBox(
              width: 360,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Luminosità di tutte',
                    style: Testi.didascalia(Colori.testo40),
                  ),
                  const SizedBox(height: 12),
                  BarraTocco(
                    larghezza: 360,
                    valore: luci.luminosita.toDouble(),
                    attiva: luci.acceso && luci.collegato,
                    onTocca: (v) => Stato().impostaGruppo(luminosita: v.round()),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            SizedBox(
              width: 110,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '${luci.luminosita} %',
                  style: Testi.numero(72, colore: Colori.testo92),
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La tile che apre il sotto-menu delle singole luci.
class _TileIndividuali extends StatelessWidget {
  const _TileIndividuali({required this.luci, required this.onApri});

  final Luci luci;
  final VoidCallback onApri;

  @override
  Widget build(BuildContext context) {
    final accese = luci.singole.where((l) => l.acceso).length;

    return Vetro(
      raggio: Raggi.pannello,
      piccolo: true,
      child: Tocco(
        etichetta: 'Apri le singole luci',
        onTocco: onApri,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              for (final luce in luci.singole)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: luce.acceso
                          ? Colori.coloreLuce(luce.colore).withValues(alpha: 0.22)
                          : Colori.vetroPiccolo,
                      border: Border.all(
                        color: luce.acceso
                            ? Colori.coloreLuce(luce.colore).withValues(alpha: 0.55)
                            : Colori.bordo,
                      ),
                    ),
                    child: Icon(
                      Icons.lightbulb,
                      size: 22,
                      color: luce.acceso
                          ? Colori.coloreLuce(luce.colore)
                          : Colori.spenta,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Ogni luce',
                      style: Testi.etichetta(Colori.testo92),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$accese accese · apri per regolarle',
                      style: Testi.didascalia(Colori.testo32),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 26, color: Colori.testo40),
            ],
          ),
        ),
      ),
    );
  }
}

/// Il colore di tutte e tre: sei pallini, quello in uso ha l'anello.
class _TileColore extends StatelessWidget {
  const _TileColore({
    required this.luci,
    required this.colori,
    required this.onColore,
  });

  final Luci luci;
  final List<String> colori;
  final ValueChanged<String> onColore;

  @override
  Widget build(BuildContext context) {
    final comuni = luci.singole.map((l) => l.colore).toSet();
    final uguale = comuni.length == 1 ? comuni.first : null;

    return Vetro(
      raggio: Raggi.pannello,
      piccolo: true,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Colore di tutte',
              style: Testi.didascalia(Colori.testo40),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in colori)
                  Tocco(
                    etichetta: 'Colore $c per tutte',
                    onTocco: luci.collegato ? () => onColore(c) : null,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colori.coloreLuce(c),
                        border: Border.all(
                          color: uguale == c ? Colori.testo : Colori.bordoBasso,
                          width: uguale == c ? 2 : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Una riga del sotto-menu: nome, interruttore, luminosità, colore.
class _RigaLuce extends StatelessWidget {
  const _RigaLuce({
    required this.luce,
    required this.colori,
    required this.bridge,
  });

  final Luce luce;
  final List<String> colori;
  final bool bridge;

  @override
  Widget build(BuildContext context) {
    final colore = Colori.coloreLuce(luce.colore);

    return Row(
      children: [
        Tocco(
          etichetta: '${luce.nome}, ${luce.acceso ? 'accesa' : 'spenta'}',
          onTocco: bridge
              ? () => Stato().impostaLuce(luce.id, acceso: !luce.acceso)
              : null,
          child: AnimatedContainer(
            duration: Stato().anim(Misure.stato),
            curve: CurveMovimento.uscita,
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color:
                  luce.acceso ? colore.withValues(alpha: 0.22) : Colori.vetroPiccolo,
              border: Border.all(
                color: luce.acceso ? colore.withValues(alpha: 0.55) : Colori.bordo,
              ),
            ),
            child: Icon(
              Icons.lightbulb,
              size: 22,
              color: luce.acceso ? colore : Colori.spenta,
            ),
          ),
        ),
        const SizedBox(width: 14),
        SizedBox(
          width: 140,
          child: Text(
            luce.nome,
            style: Testi.etichetta(Colori.testo92),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: BarraTocco(
            larghezza: 260,
            altezza: 14,
            sensibile: 34,
            colorePieno: colore,
            valore: luce.luminosita.toDouble(),
            attiva: luce.acceso && bridge,
            onTocca: (v) => Stato().impostaLuce(
              luce.id,
              acceso: true,
              luminosita: v.round(),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 64,
          child: Text(
            '${luce.luminosita} %',
            style: Testi.didascalia(Colori.testo40),
            textAlign: TextAlign.right,
            maxLines: 1,
          ),
        ),
        const SizedBox(width: 18),
        for (final c in colori)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Tocco(
              etichetta: 'Colore $c',
              onTocco: bridge ? () => Stato().impostaColoreLuce(luce.id, c) : null,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colori.coloreLuce(c),
                  border: Border.all(
                    color: luce.colore == c ? Colori.testo : Colori.bordoBasso,
                    width: luce.colore == c ? 2 : 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Stato del bridge Hue: non è un comando, è un dato.
class _BridgeTile extends StatelessWidget {
  const _BridgeTile({required this.luci, required this.onApri});

  final Luci luci;
  final VoidCallback onApri;

  @override
  Widget build(BuildContext context) {
    final accese = luci.singole.where((l) => l.acceso).length;
    final ok = luci.collegato;

    return Vetro(
      raggio: Raggi.pannello,
      piccolo: true,
      child: Tocco(
        etichetta: 'Apri il collegamento al bridge',
        onTocco: onApri,
        child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.router_outlined,
                  size: 22,
                  color: ok ? Colori.menta : Colori.rosso,
                ),
                const SizedBox(width: 10),
                Text('Bridge', style: Testi.didascalia(Colori.testo40)),
                const Spacer(),
                const Icon(Icons.chevron_right, size: 20, color: Colori.testo32),
              ],
            ),
            const Spacer(),
            Text(
              ok ? 'Collegato' : 'Scollegato',
              style: Testi.valore(ok ? Colori.menta : Colori.rosso),
              maxLines: 1,
            ),
            const SizedBox(height: 4),
            Text(
              ok
                  ? '$accese accese · ${luci.luminosita} %'
                  : 'Bridge scollegato',
              style: Testi.didascalia(
                ok ? Colori.testo32 : Colori.rosso,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        ),
      ),
    );
  }
}
