import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:lumenos/config.dart';
import 'package:lumenos/modulo_aspetto.dart';
import 'package:lumenos/stato.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late Directory base;
  late Directory config;
  late Directory cache;
  late GestoreStato gestore;
  late Impostazioni impostazioni;

  setUp(() async {
    base = await Directory.systemTemp.createTemp('lumenos-sfondo');
    config = Directory('${base.path}/config')..createSync();
    cache = Directory('${base.path}/cache')..createSync();
    gestore = GestoreStato(iniziale: Stato.vuoto(), salva: (_) async {});
    impostazioni = Impostazioni(
      Configurazione.daTesto('{}', percorso: '${config.path}/config.json'),
      '${config.path}/config.json',
    );
  });

  tearDown(() async {
    await base.delete(recursive: true);
  });

  ModuloAspetto modulo() => ModuloAspetto(
    gestore: gestore,
    impostazioni: impostazioni,
    cartellaConfig: config,
    cartellaCache: cache,
  );

  List<int> foto({int larghezza = 900, int altezza = 600}) {
    final immagine = img.Image(width: larghezza, height: altezza);
    img.fill(immagine, color: img.ColorRgb8(120, 80, 200));
    return img.encodePng(immagine);
  }

  Request carica(List<int> byte) =>
      Request('POST', Uri.parse('http://locale/sfondo'), body: byte);

  test('la foto diventa 1280 × 800, sfocata, con la sua versione', () async {
    final risposta = await modulo().carica(carica(foto()));

    expect(risposta.statusCode, 200);
    final corpo = risposta.readAsString();
    expect(await corpo, contains('"versione_sfondo":1'));

    final file = File('${cache.path}/sfondo_sfocato_${impostazioni.valore.testo('aspetto', 'hash_sfondo', '')}.png');
    expect(file.existsSync(), isTrue);
    final pronta = img.decodePng(file.readAsBytesSync());
    expect(pronta, isNotNull);
    expect(pronta!.width, 1280);
    expect(pronta.height, 800);

    expect(gestore.stato.aspetto['versione_sfondo'], 1);
  });

  test('la stessa foto non si rifà', () async {
    final moduloAspetto = modulo();
    final prima = await moduloAspetto.carica(carica(foto()));
    expect(prima.statusCode, 200);

    final dopo = await moduloAspetto.carica(carica(foto()));

    expect(dopo.statusCode, 200);
    expect(await dopo.readAsString(), contains('"nuova":false'));
    expect(impostazioni.valore.intero('aspetto', 'versione_sfondo', 0), 1);
  });

  test('GET /sfondo: ETag e 304 con la stessa versione', () async {
    final moduloAspetto = modulo();
    await moduloAspetto.carica(carica(foto()));

    final prima = await moduloAspetto.risposta(
      Request('GET', Uri.parse('http://locale/sfondo')),
    );
    expect(prima.statusCode, 200);
    expect(prima.headers['content-type'], 'image/png');
    final etichetta = prima.headers['etag'];
    expect(etichetta, isNotNull);

    final seconda = await moduloAspetto.risposta(
      Request(
        'GET',
        Uri.parse('http://locale/sfondo'),
        headers: {'if-none-match': etichetta!},
      ),
    );
    expect(seconda.statusCode, 304);
  });

  test('senza sfondo caricato: 404', () async {
    final risposta = await modulo().risposta(
      Request('GET', Uri.parse('http://locale/sfondo')),
    );
    expect(risposta.statusCode, 404);
  });

  test('oltre 8 MB: 413', () async {
    final risposta = await modulo().carica(
      carica(List<int>.filled(9 * 1024 * 1024, 7)),
    );
    expect(risposta.statusCode, 413);
  });

  test('un file che non è un immagine: 400', () async {
    final risposta = await modulo().carica(carica('non è una foto'.codeUnits));
    expect(risposta.statusCode, 400);
  });
}
