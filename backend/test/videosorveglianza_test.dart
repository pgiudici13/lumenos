import 'dart:convert';
import 'dart:io';

import 'package:lumenos/config.dart';
import 'package:lumenos/modulo_videosorveglianza.dart';
import 'package:lumenos/server.dart';
import 'package:lumenos/stato.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  group('modulo videosorveglianza', () {
    late Directory base;
    late GestoreStato gestore;
    late ModuloVideosorveglianza modulo;

    Impostazioni conAttiva(bool attiva) => Impostazioni(
          Configurazione.daTesto(
            jsonEncode({
              'videosorveglianza': {'attiva': attiva}
            }),
          ),
          '',
        );

    setUp(() async {
      base = await Directory.systemTemp.createTemp('lumenos-video');
      gestore = GestoreStato(iniziale: Stato.vuoto(), salva: (_) async {});
      modulo = ModuloVideosorveglianza(
        gestore: gestore,
        impostazioni: conAttiva(true),
        cartella: Directory('${base.path}/videosorveglianza'),
      );
      await modulo.avvia();
    });

    tearDown(() async {
      await base.delete(recursive: true);
    });

    test('attiva in configurazione: si accende da sola all avvio', () async {
      // Lo stato di avvio viene da config.json; il comando resta dalla
      // pagina del tablet.
      final acceso = ModuloVideosorveglianza(
        gestore: gestore,
        impostazioni: conAttiva(true),
        cartella: Directory('${base.path}/v3'),
      );
      await acceso.avvia();
      expect(gestore.stato.videosorveglianza['stato'], 'attiva');
      expect(await acceso.riceviFrame([0xFF, 0xD8, 0xFF]), 200);
    });

    test('da spenta: imposta accende, riceviFrame senza accensione da 503', () async {
      // setUp ha gia avviato il modulo con attiva:true; qui si spegne e
      // si riaccende dalla pagina (imposta): la privacy e' il comando.
      expect(await modulo.imposta(attiva: false), isTrue);
      expect(await modulo.riceviFrame([0xFF, 0xD8]), 503);
      expect(await modulo.imposta(attiva: true), isTrue);
      expect(await modulo.riceviFrame([0xFF, 0xD8, 0xFF]), 200);
    });

    test('spenta di configurazione: riceviFrame dà 503 e stato spenta', () async {
      final spento = ModuloVideosorveglianza(
        gestore: gestore,
        impostazioni: conAttiva(false),
        cartella: Directory('${base.path}/v2'),
      );
      await spento.avvia();
      expect(gestore.stato.videosorveglianza['stato'], 'spenta');
      expect(await spento.riceviFrame([0xFF, 0xD8, 0xFF]), 503);
      // Il comando dalla pagina funziona anche da config spenta.
      expect(await spento.imposta(attiva: true), isTrue);
      expect(await spento.riceviFrame([0xFF, 0xD8, 0xFF]), 200);
    });

    test('foto non JPEG: 400, niente file', () async {
      await modulo.imposta(attiva: true);
      expect(await modulo.riceviFrame(utf8.encode('non una foto')), 400);
      expect(await File('${base.path}/videosorveglianza/ultimo_frame.jpg').exists(), isFalse);
    });

    test('foto valida: salvata, contata e servita', () async {
      await modulo.imposta(attiva: true);
      final foto = [0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3];
      expect(await modulo.riceviFrame(foto), 200);
      final stato = gestore.stato.videosorveglianza;
      expect(stato['stato'], 'attiva');
      expect(stato['frame_totali'], 1);
      expect(stato['ultimo_frame'], isA<String>());

      final risposta = await modulo.ultimoFrame();
      expect(risposta.statusCode, 200);
      expect(risposta.headers['content-type'], 'image/jpeg');
      final bytes = await risposta.read().fold<List<int>>([], (a, b) => a..addAll(b));
      expect(bytes, foto);
    });

    test('oltre il limite: 413', () async {
      await modulo.imposta(attiva: true);
      final grande = List<int>.filled(ModuloVideosorveglianza.massimoByte + 1, 0);
      grande[0] = 0xFF;
      grande[1] = 0xD8;
      expect(await modulo.riceviFrame(grande), 413);
    });

    test('senza foto: ultimoFrame dà 404', () async {
      final risposta = await modulo.ultimoFrame();
      expect(risposta.statusCode, 404);
    });

    test('movimento: conta e resta attivo', () async {
      expect(await modulo.movimento(), isTrue);
      expect(gestore.stato.videosorveglianza['movimenti'], 1);
    });
  });

  group('rotte videosorveglianza', () {
    late Directory base;
    late GestoreStato gestore;
    late ServerLumen server;

    setUp(() async {
      base = await Directory.systemTemp.createTemp('lumenos-video-server');
      gestore = GestoreStato(iniziale: Stato.vuoto(), salva: (_) async {});
      final impostazioni = Impostazioni(
        Configurazione.daTesto(
          jsonEncode({
            'videosorveglianza': {'attiva': true}
          }),
        ),
        '',
      );
      final modulo = ModuloVideosorveglianza(
        gestore: gestore,
        impostazioni: impostazioni,
        cartella: Directory('${base.path}/videosorveglianza'),
      );
      await modulo.avvia();
      await modulo.imposta(attiva: true);
      server = ServerLumen(
        gestore: gestore,
        impostazioni: impostazioni,
        videosorveglianza: modulo,
      );
    });

    tearDown(() async {
      await server.chiudi();
      await base.delete(recursive: true);
    });

    Future<Response> chiama(String metodo, String percorso, {Object? corpo}) {
      return Future.value(
        server.handler(
          Request(metodo, Uri.parse('http://locale$percorso'), body: corpo),
        ),
      );
    }

    test('GET stato, POST frame, GET frame', () async {
      final statoPrima = await chiama('GET', '/videosorveglianza/stato');
      expect(statoPrima.statusCode, 200);
      var corpo = jsonDecode(await statoPrima.readAsString());
      expect(corpo['stato'], 'attiva');

      final foto = [0xFF, 0xD8, 0xFF, 0xE0, 9, 9];
      final inviata = await chiama('POST', '/videosorveglianza/frame', corpo: foto);
      expect(inviata.statusCode, 200);

      final servita = await chiama('GET', '/videosorveglianza/frame');
      expect(servita.statusCode, 200);
      expect(servita.headers['content-type'], 'image/jpeg');
    });

    test('PUT stato spegne: frame dopo dà 503', () async {
      final risposta = await chiama(
        'PUT',
        '/videosorveglianza/stato',
        corpo: jsonEncode({'attiva': false}),
      );
      expect(risposta.statusCode, 200);
      final dopo = await chiama('POST', '/videosorveglianza/frame', corpo: [0xFF, 0xD8]);
      expect(dopo.statusCode, 503);
    });

    test('POST movimento conta', () async {
      final risposta = await chiama('POST', '/videosorveglianza/movimento');
      expect(risposta.statusCode, 200);
      final corpo = jsonDecode(await risposta.readAsString());
      expect(corpo['movimenti'], 1);
    });
  });
}
