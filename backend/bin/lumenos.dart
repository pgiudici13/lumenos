import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:lumenos/config.dart';
import 'package:lumenos/modulo_aspetto.dart';
import 'package:lumenos/modulo_luci.dart';
import 'package:lumenos/modulo_meteo.dart';
import 'package:lumenos/modulo_musica.dart';
import 'package:lumenos/modulo_orologio.dart';
import 'package:lumenos/modulo_videosorveglianza.dart';
import 'package:lumenos/server.dart';
import 'package:lumenos/stato.dart';
import 'package:lumenos/token.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main(List<String> argomenti) async {
  final parser = ArgParser()
    ..addOption(
      'config',
      defaultsTo: 'config/config.json',
      help: 'File di configurazione.',
    )
    ..addOption(
      'dati',
      defaultsTo: '.',
      help: 'Cartella dati: contiene cache/ e musica/.',
    )
    ..addOption('porta', defaultsTo: '8080', help: 'Porta HTTP.')
    ..addOption('host', defaultsTo: '0.0.0.0', help: 'Indirizzo di ascolto.')
    ..addFlag(
      'senza-token',
      negatable: false,
      help: 'Solo prove in locale: nessun token richiesto.',
    )
    ..addFlag(
      'aiuto',
      abbr: 'h',
      negatable: false,
      help: 'Mostra questo testo.',
    );

  final ArgResults opzioni;
  try {
    opzioni = parser.parse(argomenti);
  } on FormatException catch (errore) {
    stderr.writeln('Argomento sbagliato: ${errore.message}');
    stderr.writeln(parser.usage);
    exit(64);
  }

  if (opzioni.flag('aiuto')) {
    stdout.writeln(parser.usage);
    return;
  }

  final percorsoConfig = opzioni.option('config')!;
  final cartellaDati = opzioni.option('dati')!;
  final porta = int.tryParse(opzioni.option('porta')!) ?? 8080;
  final host = opzioni.option('host')!;

  final cartellaCache = Directory('$cartellaDati/cache');
  await cartellaCache.create(recursive: true);
  final percorsoIstantanea = '${cartellaCache.path}/stato.json';

  final caricata = await Configurazione.leggi(File(percorsoConfig));
  if (!caricata.valida) {
    _log('Configurazione non leggibile: parto con i valori di riserva.');
  }
  final impostazioni = Impostazioni(caricata, percorsoConfig);

  final cartellaConfig = File(percorsoConfig).parent;
  final tokenFile = File('${cartellaConfig.path}/segreto.txt');
  final token = await Token.carica(tokenFile);

  final iniziale = await _leggiIstantanea(File(percorsoIstantanea));
  final gestore = GestoreStato(
    iniziale: _conConfigurazione(iniziale, caricata),
    salva: (stato) => _salvaIstantanea(File(percorsoIstantanea), stato),
  );

  final orologio = Orologio(gestore, impostazioni)..avvia();
  final meteo = ModuloMeteo(
    gestore: gestore,
    impostazioni: impostazioni,
    cartellaCache: cartellaCache,
  );
  final luci = ModuloLuci(gestore: gestore, impostazioni: impostazioni);
  final aspetto = ModuloAspetto(
    gestore: gestore,
    impostazioni: impostazioni,
    cartellaConfig: cartellaConfig,
    cartellaCache: cartellaCache,
  );

  final videosorveglianza = ModuloVideosorveglianza(
    gestore: gestore,
    impostazioni: impostazioni,
    cartella: Directory('$cartellaDati/videosorveglianza'),
  );

  final server = ServerLumen(
    gestore: gestore,
    impostazioni: impostazioni,
    meteo: meteo,
    luci: luci,
    aspetto: aspetto,
    videosorveglianza: videosorveglianza,
    token: token,
    richiedeToken: !opzioni.flag('senza-token'),
    dopoSalvataggio: (nuova, prima) async {
      await gestore.aggiorna(_conConfigurazione(gestore.stato, nuova));
      if (prima.numero('meteo', 'latitudine') !=
              nuova.numero('meteo', 'latitudine') ||
          prima.numero('meteo', 'longitudine') !=
              nuova.numero('meteo', 'longitudine')) {
        await meteo.aggiorna(forzato: true);
      }
      final bridgePrima = '${prima.testo('luci', 'bridge_ip', '')}|'
          '${prima.testo('luci', 'bridge_username', '')}';
      final bridgeDopo = '${nuova.testo('luci', 'bridge_ip', '')}|'
          '${nuova.testo('luci', 'bridge_username', '')}';
      if (bridgePrima != bridgeDopo) {
        await luci.dopoConfigurazione();
      }
    },
  );

  final musica = ModuloMusica(
    gestore: gestore,
    impostazioni: impostazioni,
    cartella: Directory('$cartellaDati/musica'),
    inviaAlTablet: server.manda,
  );
  server.musica = musica;

  final httpServer = await shelf_io.serve(server.handler, host, porta);
  httpServer.autoCompress = true;
  _log('LumenOS in ascolto su http://$host:$porta (config: $percorsoConfig)');
  if (opzioni.flag('senza-token')) {
    _log('ATTENZIONE: --senza-token. Solo per prove in locale.');
  } else {
    _log('Token in ${tokenFile.path}.');
  }

  unawaited(meteo.avvia());
  unawaited(luci.avvia());
  unawaited(musica.avvia());
  unawaited(videosorveglianza.avvia());

  Future<void> spegni() async {
    _log('Spegnimento richiesto.');
    orologio.ferma();
    meteo.ferma();
    luci.ferma();
    await httpServer.close(force: true);
    await server.chiudi();
    exit(0);
  }

  ProcessSignal.sigint.watch().listen((_) => spegni());
  if (!Platform.isWindows) {
    ProcessSignal.sigterm.watch().listen((_) => spegni());
  }
}

/// Lo stato prende dalla configurazione le parti che il telefono controlla.
Stato _conConfigurazione(Stato stato, Configurazione config) {
  return stato.copyWith(
    orologioHome: {
      'dimensione': config.intero('orologio', 'dimensione_home', 176),
      'peso': config.intero('orologio', 'peso_home', 200),
      'colore': config.testo('orologio', 'colore_home', '#F2F4F6'),
      'allineamento': config.testo('orologio', 'allineamento_home', 'centro'),
    },
    aspetto: {
      'versione_sfondo': config.intero('aspetto', 'versione_sfondo', 0),
      'luminosita': config.intero('aspetto', 'luminosita_schermo', 70),
      'riduci_movimento': config.booleano('aspetto', 'riduci_movimento', false),
    },
    griglia: _mappa(config.dati['griglia']),
  );
}

Map<String, Object?> _mappa(Object? valore) {
  if (valore is Map) {
    return valore.map((chiave, contenuto) => MapEntry('$chiave', contenuto));
  }
  return <String, Object?>{};
}

Future<Stato> _leggiIstantanea(File file) async {
  if (!await file.exists()) return Stato.vuoto();
  try {
    final letto = jsonDecode(await file.readAsString());
    if (letto is Map) {
      return Stato.daJson(
        letto.map((chiave, valore) => MapEntry('$chiave', valore)),
      );
    }
  } on FormatException {
    _log('Fotografia dello stato illeggibile: riparto da zero.');
  }
  return Stato.vuoto();
}

Future<void> _salvaIstantanea(File file, Stato stato) async {
  try {
    await scriviAtomico(file, jsonEncode(stato.versoJson()));
  } on FileSystemException catch (errore) {
    _log('Non riesco a salvare lo stato: ${errore.message}');
  }
}

void _log(String messaggio) {
  final adesso = DateTime.now().toIso8601String().substring(11, 19);
  stdout.writeln('$adesso $messaggio');
}
