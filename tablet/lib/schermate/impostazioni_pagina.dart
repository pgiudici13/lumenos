import 'package:flutter/material.dart';

import '../dati_finti.dart';
import '../stato/stato.dart';
import '../tema/font_corrente.dart';
import '../tema/misure.dart';
import '../versione.dart';
import '../vetro/barra_tocco.dart';
import '../vetro/comparsa.dart';
import '../vetro/pillola.dart';
import '../vetro/pulsante_tondo.dart';
import '../vetro/vetro.dart';

/// Impostazioni: una pagina, non una tendina.
///
/// Si apre dallo scorrimento verso l'alto (o dal centro di controllo) e si
/// chiude con la X in alto a sinistra. Colonna a sinistra per le sezioni,
/// contenuto a destra: tutte le impostazioni dell'app in un posto solo.
class ImpostazioniPagina extends StatefulWidget {
  const ImpostazioniPagina({
    super.key,
    required this.dati,
    this.sezioneIniziale = 0,
    this.onChiudi,
    this.onModificaHome,
  });

  final StatoSchermo dati;
  final int sezioneIniziale;

  final VoidCallback? onChiudi;

  /// Chiude la pagina e mette la Home in modifica.
  final VoidCallback? onModificaHome;

  @override
  State<ImpostazioniPagina> createState() => _ImpostazioniPaginaState();
}

class _ImpostazioniPaginaState extends State<ImpostazioniPagina> {
  static const List<String> _sezioni = [
    'Aspetto',
    'Orologio',
    'Home',
    'Sfondo',
    'Sistema',
  ];

  late int _sezione = widget.sezioneIniziale.clamp(0, _sezioni.length - 1);

  @override
  void didUpdateWidget(covariant ImpostazioniPagina oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sezioneIniziale != widget.sezioneIniziale) {
      _sezione = widget.sezioneIniziale.clamp(0, _sezioni.length - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dati = widget.dati;

    return Scaffold(
      backgroundColor: Colori.base,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colori.base,
          gradient: RadialGradient(
            center: Alignment(-0.7, -0.9),
            radius: 1.4,
            colors: [Color(0xFF12203A), Colori.base],
          ),
        ),
        child: SafeArea(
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
                _Intestazione(
                  onChiudi:
                      widget.onChiudi ?? () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: 28),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 300,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < _sezioni.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: SizedBox(
                                  width: 300,
                                  child: Pillola(
                                    testo: _sezioni[i],
                                    attivo: _sezione == i,
                                    onTocco: () => setState(() => _sezione = i),
                                  ),
                                ),
                              ),
                            const Spacer(),
                            Text(
                              'Restano sul tablet.',
                              style: Testi.didascalia(Colori.testo32),
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 40),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(Raggi.pannello),
                          child: SingleChildScrollView(
                            padding:
                                const EdgeInsets.only(right: 12, bottom: 24),
                            child: AnimatedSwitcher(
                              duration: Stato().anim(Misure.pagina),
                              switchInCurve: CurveMovimento.uscita,
                              switchOutCurve: CurveMovimento.uscita,
                              transitionBuilder: (child, animazione) {
                                return FadeTransition(
                                  opacity: animazione,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.04),
                                      end: Offset.zero,
                                    ).animate(animazione),
                                    child: child,
                                  ),
                                );
                              },
                              child: Column(
                                key: ValueKey(_sezione),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: _contenuto(dati),
                              ),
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
        ),
      ),
    );
  }

  List<Widget> _contenuto(StatoSchermo dati) {
    final righe = switch (_sezione) {
      1 => _orologio(dati),
      2 => _home(dati),
      3 => _sfondo(dati),
      4 => _sistema(dati),
      _ => _aspetto(dati),
    };
    // In fondo a ogni sezione: si torna a come all'avvio.
    return [...righe, const _Ripristino()];
  }

  // ------------------------------------------------------------------ aspetto

  List<Widget> _aspetto(StatoSchermo dati) {
    return [
      const _Titolo('Aspetto'),
      _Riga(
        etichetta: 'Carattere',
        children: [
          for (final f in FontCorrente.nomi)
            _pillola(
              FontCorrente.breve(f),
              attivo: dati.famiglia == f,
              famiglia: f,
              onTocco: () => Stato().impostaFamiglia(f),
            ),
        ],
      ),
      _Riga(
        etichetta: 'Disposizione',
        children: [
          for (final p in PresetGriglia.nomi)
            _pillola(
              PresetGriglia.etichette[p] ?? p,
              attivo: dati.disposizione == p,
              onTocco: () => Stato().impostaDisposizione(p),
            ),
        ],
      ),
      _Riga(
        etichetta: 'Luminosità',
        children: [
          _pillola(
            'Fissa',
            attivo: !dati.aspetto.luminositaAutomatica,
            onTocco: () => Stato().impostaLuminositaAutomatica(false),
            icona: Icons.brightness_6,
          ),
          _pillola(
            'Automatica',
            attivo: dati.aspetto.luminositaAutomatica,
            onTocco: () => Stato().impostaLuminositaAutomatica(true),
            icona: Icons.brightness_auto,
          ),
        ],
      ),
      _Riga(
        etichetta: 'Vetro',
        children: [
          _pillola(
            'Pieno',
            attivo: !dati.aspetto.vetroLeggero,
            onTocco: () {
              if (dati.aspetto.vetroLeggero) Stato().alternaVetro();
            },
          ),
          _pillola(
            'Leggero',
            attivo: dati.aspetto.vetroLeggero,
            onTocco: () {
              if (!dati.aspetto.vetroLeggero) Stato().alternaVetro();
            },
          ),
        ],
      ),
      _Riga(
        etichetta: 'Movimento',
        children: [
          _pillola(
            'Pieno',
            attivo: !dati.aspetto.riduciMovimento,
            onTocco: () {
              if (dati.aspetto.riduciMovimento) Stato().alternaMovimento();
            },
          ),
          _pillola(
            'Ridotto',
            attivo: dati.aspetto.riduciMovimento,
            onTocco: () {
              if (!dati.aspetto.riduciMovimento) Stato().alternaMovimento();
            },
          ),
        ],
      ),
      const _Nota(
        'La luminosità automatica legge il sensore di luce del tablet: con la '
        'luce accesa lo schermo sale, di notte scende. Il cursore del centro di '
        'controllo la riporta fissa appena lo tocchi. Il vetro si sfoca solo da '
        'fermo; "Leggero" toglie la sfocatura del tutto.',
      ),
    ];
  }

  // ------------------------------------------------------------------- sfondo

  List<Widget> _sfondo(StatoSchermo dati) {
    final nome = DatiFinti.etichetteSfondi[dati.aspetto.nomeSfondo] ??
        dati.aspetto.nomeSfondo;

    return [
      const _Titolo('Sfondo'),
      _Riga(
        etichetta: 'Profilo',
        children: [
          for (final s in DatiFinti.sfondi)
            _pillola(
              DatiFinti.etichetteSfondi[s] ?? s,
              attivo: dati.aspetto.nomeSfondo == s,
              onTocco: () => Stato().impostaSfondo(s),
              icona: dati.aspetto.nomeSfondo == s ? Icons.check : null,
            ),
        ],
      ),
      _Riga(
        etichetta: 'Ora',
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 10),
            child: Text(
              '$nome · 1280 × 800, già pronto per il tablet',
              style: Testi.valore(Colori.testo92),
            ),
          ),
        ],
      ),
      _Riga(
        etichetta: 'La tua immagine',
        children: [
          SizedBox(
            width: 560,
            child: Row(
              children: [
                const PulsanteTondo(
                  icona: Icons.add_photo_alternate_outlined,
                  diametro: 56,
                  etichetta: 'La tua immagine, dal telefono',
                  onTocco: null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Dal telefono, con il collegamento: carichi una foto e il '
                    'tablet la mostra a 1280 × 800. Non è ancora attivo.',
                    style: Testi.didascalia(Colori.testo40),
                    maxLines: 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      _Riga(
        etichetta: 'Tinta',
        children: [
          for (final t in DatiFinti.tinte)
            _pillola(
              DatiFinti.etichetteTinte[t] ?? t,
              attivo: dati.aspetto.tinta == t,
              onTocco: () => Stato().impostaTinta(t),
            ),
        ],
      ),
      _Riga(
        etichetta: 'Intensità tinta',
        children: [
          BarraTocco(
            larghezza: 300,
            valore: dati.aspetto.intensitaTinta / 60 * 100,
            attiva: dati.aspetto.tinta != 'nessuna',
            onTocca: (v) =>
                Stato().impostaIntensitaTinta((v / 100 * 60).round()),
          ),
          const SizedBox(width: 16),
          _valore('${dati.aspetto.intensitaTinta} %'),
        ],
      ),
      const _Nota(
        'La tinta si disegna sopra lo sfondo e sotto i pannelli. Con il '
        'collegamento la foto arriva dal telefono e il backend la prepara '
        'per il tablet.',
      ),
    ];
  }

  // ----------------------------------------------------------------- orologio

  List<Widget> _orologio(StatoSchermo dati) {
    final o = dati.orologio;

    return [
      const _Titolo('Orologio'),
      _Riga(
        etichetta: 'Formato',
        children: [
          for (final f in FormatoOrologio.tutti)
            _pillola(
              FormatoOrologio.etichette[f.name] ?? f.name,
              attivo: o.formato == f,
              onTocco: () => Stato().impostaOrologio(formato: f),
            ),
        ],
      ),
      _Riga(
        etichetta: 'Carattere',
        children: [
          _pillola(
            'Schermo',
            attivo: o.famiglia.isEmpty,
            onTocco: () => Stato().impostaOrologio(famiglia: ''),
          ),
          for (final f in FontCorrente.nomi)
            _pillola(
              FontCorrente.breve(f),
              attivo: o.famiglia == f,
              famiglia: f,
              onTocco: () => Stato().impostaOrologio(famiglia: f),
            ),
        ],
      ),
      _Riga(
        etichetta: 'Ore',
        children: [
          _pillola(
            '24 ore',
            attivo: o.ore24,
            onTocco: () => Stato().impostaOrologio(ore24: true),
          ),
          _pillola(
            '12 ore',
            attivo: !o.ore24,
            onTocco: () => Stato().impostaOrologio(ore24: false),
          ),
        ],
      ),
      _Riga(
        etichetta: 'Peso',
        children: [
          for (final peso in const [200, 300, 400])
            _pillola(
              '$peso',
              attivo: o.peso == peso,
              onTocco: () => Stato().impostaOrologio(peso: peso),
            ),
        ],
      ),
      _Riga(
        etichetta: 'Colore',
        children: [
          _colore('Bianco', Colori.testo92, o.colore),
          _colore('Ambra', Colori.accesa, o.colore),
          _colore('Blu', Colori.blu, o.colore),
          _colore('Menta', Colori.menta, o.colore),
          _colore('Rosa', Colori.coloreLuce('rosa'), o.colore),
        ],
      ),
      _Riga(
        etichetta: 'Dimensione',
        children: [
          BarraTocco(
            larghezza: 300,
            valore: (o.dimensione - 64) / 112 * 100,
            onTocca: (v) =>
                Stato().impostaOrologio(dimensione: 64 + v / 100 * 112),
          ),
          const SizedBox(width: 16),
          _valore('${o.dimensione.round()}'),
        ],
      ),
      _Riga(
        etichetta: 'Allineamento',
        children: [
          _pillola(
            'Centro',
            attivo: !o.aSinistra,
            onTocco: () => Stato().impostaOrologio(allineamento: 'centro'),
          ),
          _pillola(
            'Sinistra',
            attivo: o.aSinistra,
            onTocco: () => Stato().impostaOrologio(allineamento: 'sinistra'),
          ),
        ],
      ),
      const _Nota(
        'Con il formato analogico il quadrante è solo linee: nessun vetro, '
        'nessuna sfocatura.',
      ),
    ];
  }

  // --------------------------------------------------------------------- home

  List<Widget> _home(StatoSchermo dati) {
    final o = dati.orologio;

    return [
      const _Titolo('Home'),
      _Riga(
        etichetta: 'Modifica',
        children: [
          _pillola(
            'Sistema la Home',
            onTocco: () => widget.onModificaHome?.call(),
            icona: Icons.open_with,
          ),
          _pillola('Al centro',
              onTocco: Stato().orologioAlCentro,
              icona: Icons.center_focus_strong),
        ],
      ),
      _Riga(
        etichetta: 'Ingrandimento',
        children: [
          BarraTocco(
            larghezza: 300,
            valore: (o.scala - 0.6) / 1.4 * 100,
            onTocca: (v) => Stato().scalaOrologio(0.6 + v / 100 * 1.4),
          ),
          const SizedBox(width: 16),
          _valore('${(o.scala * 100).round()} %'),
        ],
      ),
      const _Nota(
        'Un tocco su un punto vuoto della Home apre la schermata di blocco: '
        'trascina il blocco, tira l\'angolo per ingrandirlo, tocca l\'orologio '
        'per la sua tendina.',
      ),
    ];
  }

  // ------------------------------------------------------------------ sistema

  List<Widget> _sistema(StatoSchermo dati) {
    final collegato = dati.backendRaggiungibile;
    final luci = dati.luci;

    return [
      const _Titolo('Sistema'),
      _Riga(
        etichetta: 'Versione',
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 8, bottom: 10),
            child: Text(
              'LumenOS · $versioneLumenOS',
              style: Testi.valore(Colori.accesa),
            ),
          ),
        ],
      ),
      _Riga(
        etichetta: 'Backend',
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              collegato ? 'Collegato' : 'Scollegato',
              style: Testi.valore(
                collegato ? Colori.menta : Colori.nonRaggiungibile,
              ),
            ),
          ),
        ],
      ),
      _Riga(
        etichetta: 'Bridge Hue',
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              luci.collegato ? 'Collegato' : 'Scollegato',
              style: Testi.valore(luci.collegato ? Colori.menta : Colori.rosso),
            ),
          ),
        ],
      ),

      _Riga(
        etichetta: 'Tablet',
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 10),
            child: Text(
              'ASUS P00C · Android 7 · 1280 × 800',
              style: Testi.didascalia(Colori.testo64),
            ),
          ),
        ],
      ),
      const _Nota(
        'Il backend non c\'è ancora: il tablet lo dice e non manda comandi. '
        '"Backend" qui sopra accende lo stato finto per provare lo schermo '
        'come se fosse collegato.',
      ),
    ];
  }

  Widget _pillola(
    String testo, {
    required VoidCallback onTocco,
    bool attivo = false,
    IconData? icona,
    String? famiglia,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 10, bottom: 10),
      child: Pillola(
        testo: testo,
        attivo: attivo,
        onTocco: onTocco,
        icona: icona,
        famiglia: famiglia,
      ),
    );
  }

  Widget _colore(String nome, Color colore, Color attuale) {
    return Padding(
      padding: const EdgeInsets.only(right: 10, bottom: 10),
      child: Pillola(
        testo: nome,
        attivo: attuale == colore,
        onTocco: () => Stato().impostaColoreOrologio(colore),
      ),
    );
  }

  Widget _valore(String testo) {
    return SizedBox(
      width: 96,
      child: Text(testo, style: Testi.didascalia(Colori.testo40), maxLines: 1),
    );
  }
}

/// In fondo a ogni sezione: rimette tutto come all'avvio.
class _Ripristino extends StatelessWidget {
  const _Ripristino();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Separatore(),
          const SizedBox(height: 20),
          Pillola(
            testo: 'Ripristina tutto',
            icona: Icons.restart_alt,
            attivo: false,
            onTocco: Stato().ripristina,
          ),
          const SizedBox(height: 12),
          Text(
            'Carattere, sfondo, tinta, griglia, orologio, vetro e movimento '
            'tornano come all\'avvio.',
            style: Testi.didascalia(Colori.testo32),
          ),
        ],
      ),
    );
  }
}

class _Intestazione extends StatelessWidget {
  const _Intestazione({required this.onChiudi});

  final VoidCallback onChiudi;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PulsanteTondo(
          icona: Icons.close,
          diametro: 48,
          etichetta: 'Chiudi le impostazioni',
          attivo: false,
          onTocco: onChiudi,
        ),
        const SizedBox(width: 20),
        Comparsa(
          child: Text('Impostazioni', style: Testi.titolo(Colori.testo)),
        ),
        const Spacer(),
        Text('LumenOS · tablet', style: Testi.didascalia(Colori.testo32)),
      ],
    );
  }
}

class _Titolo extends StatelessWidget {
  const _Titolo(this.testo);

  final String testo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Text(testo, style: Testi.etichetta(Colori.testo64)),
    );
  }
}

class _Nota extends StatelessWidget {
  const _Nota(this.testo);

  final String testo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Text(
        testo,
        style: Testi.didascalia(Colori.testo32),
        textAlign: TextAlign.left,
      ),
    );
  }
}

class _Riga extends StatelessWidget {
  const _Riga({required this.etichetta, required this.children});

  final String etichetta;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 220,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                etichetta,
                style: Testi.didascalia(Colori.testo64),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Wrap(children: children),
            ),
          ),
        ],
      ),
    );
  }
}
