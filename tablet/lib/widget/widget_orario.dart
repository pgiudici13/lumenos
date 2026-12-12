import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';

/// Widget "orario": ora grande, data sotto. Quando il pannello è largo, il
/// luogo va a destra sullo stesso blocco.
class WidgetOrario extends StatelessWidget {
  const WidgetOrario({
    super.key,
    required this.dati,
    this.compatto = false,
  });

  final StatoSchermo dati;
  final bool compatto;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, vincoli) {
        final largo = vincoli.maxWidth > 420;
        final orchestra = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Se il carattere è più largo del previsto, l'ora si rimpicciolisce
            // invece di andare a capo.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                dati.ora,
                maxLines: 1,
                style: Testi.ora(
                  compatto ? 76 : 96,
                  FontWeight.w200,
                  Colori.testo92,
                ),
              ),
            ),
            SizedBox(height: compatto ? 8 : 12),
            Text(
              dati.data,
              style: Testi.etichetta(Colori.testo64),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );

        if (!largo) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              orchestra,
              if (!compatto) ...[
                const SizedBox(height: 4),
                Text(
                  dati.luogo,
                  style: Testi.didascalia(Colori.testo40),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: orchestra),
            const SizedBox(width: 24),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                dati.luogo,
                style: Testi.didascalia(Colori.testo40),
                maxLines: 1,
              ),
            ),
          ],
        );
      },
    );
  }
}
