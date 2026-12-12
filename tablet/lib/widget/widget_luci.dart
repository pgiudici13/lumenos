import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';
import '../vetro/barra_tocco.dart';
import '../vetro/pulsante_tondo.dart';

/// Widget "luci": solo il gruppo. Un tocco accende o spegne tutto, la barra
/// imposta la luminosità, i tre pallini dicono il colore delle singole.
///
/// Le tre luci separate compaiono quando si apre il widget: così la tile della
/// griglia sta pulita.
class WidgetLuci extends StatelessWidget {
  const WidgetLuci({super.key, required this.luci});

  final Luci luci;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, vincoli) {
        final stretto = vincoli.maxWidth < 260;
        final accese = luci.singole.where((l) => l.acceso).length;
        final collegato = luci.collegato;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PulsanteTondo(
                  icona:
                      luci.acceso ? Icons.lightbulb : Icons.lightbulb_outline,
                  attivo: luci.acceso && collegato,
                  diametro: stretto ? 64 : 88,
                  etichetta:
                      luci.acceso ? 'Spegni le luci' : 'Accendi le luci',
                  onTocco: collegato
                      ? () => Stato().impostaGruppo(acceso: !luci.acceso)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        luci.acceso ? 'Accese' : 'Spente',
                        style: Testi.etichetta(
                          luci.acceso ? Colori.testo92 : Colori.testo64,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$accese di ${luci.singole.length}',
                        style: Testi.didascalia(Colori.testo40),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (!stretto) ...[
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 96,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${luci.luminosita} %',
                        style: Testi.valore(Colori.testo92),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const Spacer(),
            // I colori delle tre lampadine, in fila.
            Row(
              children: [
                for (final l in luci.singole)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: l.acceso
                            ? Colori.coloreLuce(l.colore)
                            : Colori.coloreLuce(l.colore).withValues(alpha: 0.28),
                        border: Border.all(color: Colori.bordo),
                      ),
                    ),
                  ),
                const Spacer(),
                Text(
                  stretto ? '${luci.luminosita} %' : '',
                  style: Testi.didascalia(Colori.testo40),
                  maxLines: 1,
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 32,
              child: LayoutBuilder(
                builder: (context, barra) => BarraTocco(
                  larghezza: barra.maxWidth,
                  altezza: 14,
                  sensibile: 32,
                  valore: luci.luminosita.toDouble(),
                  attiva: luci.acceso && collegato,
                  onTocca: (v) => Stato().impostaGruppo(luminosita: v.round()),
                ),
              ),
            ),
            if (!collegato) ...[
              const SizedBox(height: 8),
              Text(
                'Scollegato',
                style: Testi.didascalia(Colori.rosso),
                maxLines: 1,
              ),
            ],
          ],
        );
      },
    );
  }
}
