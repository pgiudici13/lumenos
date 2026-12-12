import 'package:flutter/material.dart';

import '../stato/stato.dart';
import '../tema/misure.dart';
import '../vetro/barra_tocco.dart';
import '../vetro/comparsa.dart';
import '../vetro/pillola.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/vetro.dart';

/// Tendina dall'alto: luminosità, audio, comandi e stato del sistema.
///
/// Non comanda le luci: quelle stanno nella loro pagina. Qui c'è quello che
/// serve di rado ma deve essere a portata di dito: lo schermo, il volume, i
/// comandi rapidi e lo stato del backend. I due cursori sono verticali e
/// grandi, come su un telefono.
class CentroControllo extends StatelessWidget {
  const CentroControllo({
    super.key,
    required this.dati,
    required this.onChiudi,
    this.onImpostazioni,
  });

  final StatoSchermo dati;
  final VoidCallback onChiudi;

  /// Apre la pagina delle impostazioni.
  final VoidCallback? onImpostazioni;

  static const double altezza = 476;

  @override
  Widget build(BuildContext context) {
    final collegato = dati.backendRaggiungibile;

    return Vetro(
      raggio: Raggi.blocco,
      opaco: true,
      // Il centro di controllo non sfoca mai: si apre e si chiude spesso, e il
      // filtro qui costava frame per niente.
      senzaSfocatura: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 22, 28, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Intestazione(
              dati: dati,
              collegato: collegato,
              onChiudi: onChiudi,
            ),
            const SizedBox(height: 18),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: Comparsa(
                      indice: 1,
                      child: _Blocco(
                        titolo: 'Schermo e audio',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // L'interruttore della luminosità automatica sta
                            // nella luminosità: è lì che uno lo cerca.
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Pillola(
                                testo: 'Automatica',
                                icona: Icons.brightness_auto,
                                attivo: dati.aspetto.luminositaAutomatica,
                                onTocco: () => Stato().impostaLuminositaAutomatica(
                                  !dati.aspetto.luminositaAutomatica,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                            Expanded(
                              child: _Cursore(
                                icona: Icons.brightness_6,
                                etichetta: 'Luminosità',
                                notifica: Stato().luminosita,
                                minimo: 10,
                                onTocca: (v) =>
                                    Stato().impostaLuminosita(v.round(), avvisa: false),
                                onRilascia: () => Stato().impostaLuminosita(
                                  Stato().luminosita.value,
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: _Cursore(
                                icona: Icons.volume_up,
                                etichetta: 'Volume',
                                notifica: Stato().volume,
                                colore: Colori.menta,
                                onTocca: (v) =>
                                    Stato().impostaVolume(v.round(), avvisa: false),
                                onRilascia: () =>
                                    Stato().impostaVolume(Stato().volume.value),
                              ),
                            ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 5,
                    child: Comparsa(
                      indice: 2,
                      child: _Blocco(
                        titolo: 'Comandi',
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 14,
                          children: [
                            _Comando(
                              icona: Icons.wallpaper,
                              etichetta: 'Sfondo',
                              onTocco: Stato().prossimoSfondo,
                            ),
                            _Comando(
                              icona: Icons.refresh,
                              etichetta: 'Meteo',
                              onTocco: Stato().aggiornaMeteo,
                            ),
                            _Comando(
                              icona: Icons.motion_photos_off,
                              etichetta: 'Movimento',
                              attivo: dati.aspetto.riduciMovimento,
                              onTocco: Stato().alternaMovimento,
                            ),

                            if (onImpostazioni != null)
                              _Comando(
                                icona: Icons.tune,
                                etichetta: 'Impostazioni',
                                onTocco: onImpostazioni!,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 4,
                    child: Comparsa(
                      indice: 3,
                      child: _Blocco(
                        titolo: 'Sistema',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Voce(
                              nome: 'Backend',
                              valore: collegato ? 'Collegato' : 'Scollegato',
                              colore: collegato ? Colori.menta : Colori.rosso,
                            ),
                            _Voce(
                              nome: 'Ultimo dato',
                              valore: dati.ultimoAggiornamento,
                            ),
                            const _Voce(
                              nome: 'Tablet',
                              valore: '192.168.99.191',
                            ),
                            _Voce(
                              nome: 'Bridge Hue',
                              valore: dati.luci.collegato
                                  ? 'Collegato'
                                  : 'Scollegato',
                              colore: dati.luci.collegato
                                  ? Colori.menta
                                  : Colori.rosso,
                            ),
                            const Spacer(),
                            Text(
                              collegato
                                  ? 'Dati dal backend'
                                  : 'Nessun comando al backend',
                              style: Testi.didascalia(
                                collegato ? Colori.testo40 : Colori.rosso,
                              ),
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Intestazione extends StatelessWidget {
  const _Intestazione({
    required this.dati,
    required this.collegato,
    required this.onChiudi,
  });

  final StatoSchermo dati;
  final bool collegato;
  final VoidCallback onChiudi;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Comparsa(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(dati.ora, style: Testi.numero(52)),
                const SizedBox(width: 18),
                Flexible(
                  child: Text(
                    '${dati.data} · ${dati.luogo}',
                    style: Testi.etichetta(Colori.testo64),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        _StatoChip(
          collegato: collegato,
          testo: collegato ? 'Backend collegato' : 'Backend scollegato',
        ),
        const SizedBox(width: 14),
        PulsanteTondo(
          icona: Icons.keyboard_arrow_up,
          diametro: 52,
          etichetta: 'Chiudi il centro di controllo',
          onTocco: onChiudi,
        ),
      ],
    );
  }
}

/// Cursore verticale con icona, etichetta e percentuale: la parte che conta di
/// questa tendina.
class _Cursore extends StatelessWidget {
  const _Cursore({
    required this.icona,
    required this.etichetta,
    required this.notifica,
    required this.onTocca,
    required this.onRilascia,
    this.minimo = 0,
    this.colore = Colori.testo92,
  });

  final IconData icona;
  final String etichetta;

  /// Il valore vivo: cambia a ogni movimento del dito senza ricostruire la
  /// tendina.
  final ValueNotifier<int> notifica;

  final ValueChanged<double> onTocca;
  final VoidCallback onRilascia;

  /// Il valore più basso che il cursore può dare: lo schermo non va sotto 10.
  final double minimo;

  final Color colore;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, vincoli) {
        final altezzaBarra = (vincoli.maxHeight - 94).clamp(70.0, 260.0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icona, size: 22, color: Colori.testo64),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    etichetta,
                    style: Testi.didascalia(Colori.testo40),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ValueListenableBuilder<int>(
              valueListenable: notifica,
              builder: (context, valore, _) => Column(
                children: [
                  BarraVerticale(
                    larghezza: 52,
                    altezza: altezzaBarra,
                    valore: valore.toDouble(),
                    colorePieno: colore,
                    onTocca: (v) => onTocca(v.clamp(minimo, 100)),
                    onRilascia: onRilascia,
                  ),
                  const SizedBox(height: 10),
                  // Larghezza fissa: se il numero cambia cifre il testo non
                  // cambia misura e la tendina non si riposiziona a ogni pixel.
                  SizedBox(
                    width: 90,
                    height: 36,
                    child: Text(
                      '$valore %',
                      style: Testi.etichetta(colore).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Comando extends StatelessWidget {
  const _Comando({
    required this.icona,
    required this.etichetta,
    required this.onTocco,
    this.attivo = false,
  });

  final IconData icona;
  final String etichetta;
  final VoidCallback onTocco;
  final bool attivo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 108,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulsanteTondo(
            icona: icona,
            diametro: 60,
            attivo: attivo,
            etichetta: etichetta,
            onTocco: onTocco,
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 26,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                etichetta,
                style:
                    Testi.didascalia(attivo ? Colori.accesa : Colori.testo40)
                        .copyWith(fontSize: 19),
                maxLines: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Piccolo pannello dentro la tendina: titolo e contenuto.
class _Blocco extends StatelessWidget {
  const _Blocco({required this.titolo, required this.child});

  final String titolo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Vetro(
      raggio: Raggi.riga,
      piccolo: true,
      ombra: false,
      senzaSfocatura: true,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titolo, style: Testi.didascalia(Colori.testo32), maxLines: 1),
            const SizedBox(height: 12),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _Voce extends StatelessWidget {
  const _Voce({required this.nome, required this.valore, this.colore});

  final String nome;
  final String valore;
  final Color? colore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 132,
            child: Text(
              nome,
              style: Testi.didascalia(Colori.testo40),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: Text(
              valore,
              style: Testi.didascalia(colore ?? Colori.testo92),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatoChip extends StatelessWidget {
  const _StatoChip({required this.collegato, required this.testo});

  final bool collegato;
  final String testo;

  @override
  Widget build(BuildContext context) {
    final colore = collegato ? Colori.menta : Colori.rosso;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: colore.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Raggi.chip),
        border: Border.all(color: colore.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: colore),
          ),
          const SizedBox(width: 10),
          Text(testo, style: Testi.didascalia(colore), maxLines: 1),
        ],
      ),
    );
  }
}
