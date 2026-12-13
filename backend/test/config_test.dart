import 'package:lumenos/config.dart';
import 'package:test/test.dart';

void main() {
  test('senza file si usano i valori di riserva', () {
    final config = Configurazione.daTesto('{}');
    expect(config.valida, isTrue);
    expect(config.testo('meteo', 'luogo', '?'), 'Pavia');
    expect(config.numero('meteo', 'latitudine'), isNull);
    expect(config.booleano('orologio', 'anno', true), isFalse);
    expect(config.intero('meteo', 'intervallo_minuti', 0), 12);
  });

  test('un campo sbagliato usa la riserva, il resto resta', () {
    final config = Configurazione.daTesto(
      '{"meteo":{"luogo":"Milano","intervallo_minuti":"tanto"},"orologio":{"anno":true}}',
    );
    expect(config.testo('meteo', 'luogo', 'Pavia'), 'Milano');
    expect(config.intero('meteo', 'intervallo_minuti', 12), 12);
    expect(config.booleano('orologio', 'anno', false), isTrue);
  });

  test('i campi sconosciuti si conservano', () {
    final config = Configurazione.daTesto(
      '{"nuovo":{"a":1},"meteo":{"luogo":"Milano"},"altro":[1,2]}',
    );
    final json = config.versoJson();
    expect(json['nuovo'], {'a': 1});
    expect(json['altro'], [1, 2]);
    expect(config.testo('meteo', 'luogo', 'Pavia'), 'Milano');
  });

  test('un file rotto non fa cadere il backend', () {
    for (final testo in ['non json', '[1,2,3]', '']) {
      final config = Configurazione.daTesto(testo);
      expect(config.valida, isFalse);
      expect(config.testo('meteo', 'luogo', 'Pavia'), 'Pavia');
    }
  });
}
