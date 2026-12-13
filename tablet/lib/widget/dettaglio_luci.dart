import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';
import '../vetro/barra_tocco.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/tocco.dart';
import '../vetro/vetro.dart';

/// Dettaglio delle luci: si apre toccando il widget della griglia.
///
/// Qui ci sono le tre luci separate, ognuna con il suo colore: un tocco
/// accende o spegne, la barra cambia la luminosità, i pallini cambiano il
/// colore. Senza bridge collegato i comandi sono spenti.
class DettaglioLuci extends StatelessWidget {
  const DettaglioLuci({super.key, required this.dati});

  final StatoSchermo dati;

  static const List<String> colori = [
    'caldo',
    'bianco',
    'arancio',
    'blu',
    'rosa',
    'verde',
  ];

  @override
  Widget build(BuildContext context) {
    final luci = dati.luci;
    final accese = luci.singole.where((l) => l.acceso).length;
    final collegato = luci.collegato;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            PulsanteTondo(
              icona: luci.acceso ? Icons.lightbulb : Icons.lightbulb_outline,
              attivo: luci.acceso && collegato,
              diametro: 64,
              etichetta: luci.acceso ? 'Spegni le luci' : 'Accendi le luci',
              onTocco: collegato
                  ? () => Stato().impostaGruppo(acceso: !luci.acceso)
                  : null,
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  luci.acceso ? 'Accese' : 'Spente',
                  style: Testi.etichetta(Colori.testo92),
                ),
                const SizedBox(height: 2),
                Text(
                  collegato
                      ? '$accese di ${luci.singole.length} accese · ${luci.luminosita} %'
                      : 'Bridge scollegato: nessun comando',
                  style: Testi.didascalia(
                    collegato ? Colori.testo40 : Colori.rosso,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              width: 340,
              child: BarraTocco(
                larghezza: 340,
                valore: luci.luminosita.toDouble(),
                attiva: luci.acceso && collegato,
                onTocca: (v) => Stato().impostaGruppo(luminosita: v.round()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Separatore(),
        Expanded(
          child: Column(
            children: [
              for (final l in luci.singole)
                Expanded(child: _RigaLuce(luce: l, collegato: collegato)),
            ],
          ),
        ),
      ],
    );
  }
}

class _RigaLuce extends StatelessWidget {
  const _RigaLuce({required this.luce, required this.collegato});

  final bool collegato;

  final Luce luce;

  @override
  Widget build(BuildContext context) {
    final colore = Colori.coloreLuce(luce.colore);

    return Row(
      children: [
        Tocco(
          etichetta: '${luce.nome}, ${luce.acceso ? 'accesa' : 'spenta'}',
          onTocco: collegato
              ? () => Stato().impostaLuce(luce.id, acceso: !luce.acceso)
              : null,
          child: AnimatedContainer(
            duration: Stato().anim(Misure.stato),
            curve: CurveMovimento.uscita,
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: luce.acceso ? colore.withValues(alpha: 0.22) : Colori.vetroPiccolo,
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
          width: 150,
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
                        attiva: luce.acceso && collegato,
            onTocca: (v) {
              if (collegato) {
                Stato().impostaLuce(
                  luce.id,
                  acceso: true,
                  luminosita: v.round(),
                );
              }
            },
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 60,
          child: Text(
            '${luce.luminosita} %',
            style: Testi.didascalia(Colori.testo40),
            textAlign: TextAlign.right,
            maxLines: 1,
          ),
        ),
        const SizedBox(width: 20),
        // Colore della lampadina: sei pallini, quello scelto ha l'anello.
        for (final c in DettaglioLuci.colori)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Tocco(
              etichetta: 'Colore $c',
              onTocco: collegato
                  ? () => Stato().impostaColoreLuce(luce.id, c)
                  : null,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colori.coloreLuce(c),
                  border: Border.all(
                    color: luce.colore == c
                        ? Colori.testo
                        : Colori.bordoBasso,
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
