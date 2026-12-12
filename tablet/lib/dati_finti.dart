import 'stato/modelli.dart';
import 'tema/misure.dart';

/// Disposizioni della griglia fra cui scegliere nelle impostazioni.
class PresetGriglia {
  const PresetGriglia._();

  static const String classica = 'classica';
  static const String meteo = 'meteo';
  static const String luci = 'luci';
  static const String musica = 'musica';

  static const List<String> nomi = [classica, meteo, luci, musica];

  static const Map<String, String> etichette = {
    classica: 'Classica',
    meteo: 'Meteo',
    luci: 'Luci',
    musica: 'Musica',
  };

  /// Ogni disposizione copre i 12 slot senza sovrapposizioni e senza mezze
  /// tile: un widget occupa 1×1, 2×1, 1×2 o 2×2 tile, niente di intermedio.
  /// Niente doppioni: la temperatura non compare più, perché era la stessa
  /// cosa del meteo sulla stessa pagina.
  static List<VoceGriglia> costruisci(String nome) {
    switch (nome) {
      // Meteo in alto a destra, musica grande, luci sotto.
      case meteo:
        return const [
          VoceGriglia(slot: 1, widget: 'meteo', dimensione: '2x2'),
          VoceGriglia(slot: 3, widget: 'orario', dimensione: '2x1'),
          VoceGriglia(slot: 7, widget: 'luci', dimensione: '2x2'),
          VoceGriglia(slot: 9, widget: 'musica', dimensione: '2x1'),
        ];
      // Luci grandi; meteo compatto, musica in basso.
      case luci:
        return const [
          VoceGriglia(slot: 1, widget: 'luci', dimensione: '2x2'),
          VoceGriglia(slot: 3, widget: 'orario', dimensione: '2x1'),
          VoceGriglia(slot: 7, widget: 'meteo', dimensione: '2x1'),
          VoceGriglia(slot: 9, widget: 'musica', dimensione: '2x1'),
          VoceGriglia(slot: 11, widget: 'data', dimensione: '1x1'),
          VoceGriglia(slot: 12, widget: 'titolo', dimensione: '1x1'),
        ];
      // Musica grande; meteo compatto, luci in basso.
      case musica:
        return const [
          VoceGriglia(slot: 1, widget: 'musica', dimensione: '2x2'),
          VoceGriglia(slot: 3, widget: 'orario', dimensione: '2x1'),
          VoceGriglia(slot: 7, widget: 'meteo', dimensione: '2x1'),
          VoceGriglia(slot: 9, widget: 'luci', dimensione: '2x1'),
          VoceGriglia(slot: 11, widget: 'data', dimensione: '1x1'),
          VoceGriglia(slot: 12, widget: 'titolo', dimensione: '1x1'),
        ];
      // Orologio in alto, meteo a destra, musica grande, luci strette.
      default:
        return const [
          VoceGriglia(slot: 1, widget: 'orario', dimensione: '2x1'),
          VoceGriglia(slot: 3, widget: 'data', dimensione: '1x1'),
          VoceGriglia(slot: 4, widget: 'meteo', dimensione: '1x2'),
          VoceGriglia(slot: 5, widget: 'musica', dimensione: '2x2'),
          VoceGriglia(slot: 7, widget: 'luci', dimensione: '1x2'),
          VoceGriglia(slot: 12, widget: 'titolo', dimensione: '1x1'),
        ];
    }
  }
}

/// Dati di prova della tappa 2. Il backend della tappa 3 li sostituisce con
/// quelli veri: il resto dell'app non cambia.
class DatiFinti {
  const DatiFinti._();

  /// Sfondi disponibili per la prova. Nel progetto vero sono i frame che
  /// arrivano dal backend, già sfocati.
  static const List<String> sfondi = ['notte', 'alba', 'salotto', 'gradiente'];

  static const Map<String, String> etichetteSfondi = {
    'notte': 'Notte',
    'alba': 'Alba',
    'salotto': 'Salotto',
    'gradiente': 'Gradiente',
  };

  /// Tinte personali sopra lo sfondo scelto.
  static const List<String> tinte = [
    'nessuna',
    'ambra',
    'menta',
    'blu',
    'viola',
  ];

  static const Map<String, String> etichetteTinte = {
    'nessuna': 'Nessuna',
    'ambra': 'Ambra',
    'menta': 'Menta',
    'blu': 'Blu',
    'viola': 'Viola',
  };

  static StatoSchermo statoIniziale() {
    final adesso = DateTime.now();
    return StatoSchermo(
      ora:
          '${adesso.hour.toString().padLeft(2, '0')}:${adesso.minute.toString().padLeft(2, '0')}',
      data: 'venerdì 11 dicembre',
      // Il tablet sta a Pavia: il meteo è di Pavia.
      luogo: 'Pavia',
      // Dati di prova. Il meteo vero lo prende il backend: il tablet lo
      // riceve già pronto e non chiama nessun servizio.
      meteo: const Meteo(
        temperatura: 7.4,
        min: 3.1,
        max: 9.8,
        vento: 6.2,
        icona: IconaMeteo.pocoNuvoloso,
        aggiornato: '22:30',
        valido: true,
        percepita: 6.1,
        umidita: 74,
        precipitazioni: 0,
        pressione: 1018,
        alba: '07:14',
        tramonto: '16:38',
      ),
      // Il bridge Hue non è collegato: il tablet lo dice e non manda comandi.
      // Lo stato vero arriverà dal backend, alla tappa del collegamento.
      luci: const Luci(
        acceso: true,
        luminosita: 40,
        stato: 'scollegato',
        singole: [
          Luce(
            id: '4',
            nome: 'Sinistra',
            acceso: true,
            luminosita: 40,
            colore: 'caldo',
          ),
          Luce(
            id: '5',
            nome: 'Centro',
            acceso: true,
            luminosita: 55,
            colore: 'blu',
          ),
          Luce(
            id: '6',
            nome: 'Destra',
            acceso: false,
            luminosita: 30,
            colore: 'rosa',
          ),
        ],
      ),
      griglia: Griglia(
        versione: 1,
        voci: PresetGriglia.costruisci(PresetGriglia.classica),
      ),
      orologio: const OrologioHome(
        dimensione: 176,
        peso: 200,
        colore: Colori.testo92,
        allineamento: 'centro',
        // Centro del blocco, in dp: un po' sopra la metà, come prima.
        centroX: 640,
        centroY: 300,
      ),
      aspetto: const Aspetto(
        versioneSfondo: 1,
        nomeSfondo: 'notte',
        luminosita: 70,
        luminositaAutomatica: false,
        riduciMovimento: false,
      ),
      musica: const Musica(
        attiva: true,
        brano: 'Notturno op. 9 n. 2',
        artista: 'Chopin',
        inRiproduzione: true,
        posizione: Duration(seconds: 93),
        durata: Duration(seconds: 241),
      ),
      // Il backend non esiste ancora: il tablet non finge di essere
      // collegato e non c'è nessun interruttore per fingere il contrario.
      backendRaggiungibile: false,
      famiglia: 'Inter',
      disposizione: PresetGriglia.classica,
      ultimoAggiornamento: '22:41',
    );
  }
}
