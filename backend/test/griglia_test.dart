import 'dart:convert';

import 'package:lumenos/griglia.dart';
import 'package:test/test.dart';

void main() {
  Map<String, Object?> griglia(List<Map<String, Object?>> slot) => {
    'slot': slot,
  };

  test('la griglia di partenza è valida', () {
    final esito = validaGriglia(jsonDecode(grigliaDiProva()));
    expect(esito.valida, isTrue, reason: esito.errore);
    expect((esito.griglia!['slot']! as List<Object?>), hasLength(3));
  });

  test('slot sovrapposti: rifiutata', () {
    final esito = validaGriglia(
      griglia([
        {'slot': 1, 'widget': 'orario', 'dimensione': '2x1'},
        {'slot': 2, 'widget': 'meteo', 'dimensione': '1x1'},
      ]),
    );
    expect(esito.valida, isFalse);
    expect(esito.errore, contains('sovrapposti'));
  });

  test('widget ripetuto: rifiutata', () {
    final esito = validaGriglia(
      griglia([
        {'slot': 1, 'widget': 'orario', 'dimensione': '1x1'},
        {'slot': 3, 'widget': 'orario', 'dimensione': '1x1'},
      ]),
    );
    expect(esito.valida, isFalse);
    expect(esito.errore, contains('ripetuto'));
  });

  test('due vuoti sono ammessi', () {
    final esito = validaGriglia(
      griglia([
        {'slot': 1, 'widget': 'vuoto', 'dimensione': '1x1'},
        {'slot': 2, 'widget': 'vuoto', 'dimensione': '1x1'},
      ]),
    );
    expect(esito.valida, isTrue, reason: esito.errore);
  });

  test('widget fuori griglia: rifiutata', () {
    final esito = validaGriglia(
      griglia([
        {'slot': 12, 'widget': 'meteo', 'dimensione': '2x1'},
      ]),
    );
    expect(esito.valida, isFalse);
  });

  test('slot fuori misura: rifiutata', () {
    final esito = validaGriglia(
      griglia([
        {'slot': 13, 'widget': 'meteo', 'dimensione': '1x1'},
      ]),
    );
    expect(esito.valida, isFalse);
    expect(esito.errore, contains('fuori griglia'));
  });

  test('widget sconosciuto: rifiutata', () {
    final esito = validaGriglia(
      griglia([
        {'slot': 1, 'widget': 'biliardo', 'dimensione': '1x1'},
      ]),
    );
    expect(esito.valida, isFalse);
    expect(esito.errore, contains('sconosciuto'));
  });

  test('griglia vuota: ammessa', () {
    final esito = validaGriglia(griglia([]));
    expect(esito.valida, isTrue);
    expect(esito.griglia!['slot'], isEmpty);
  });
}
