/// Carattere scelto nelle impostazioni. Sta qui, in un posto senza dipendenze,
/// così anche `Testi` e il tema lo leggono senza giri di importazioni.
///
/// Gli ultimi cinque arrivano dai font aperti di Google: due sono variabili
/// (`Space Grotesk`, `DM Sans`, `Playfair Display`, `JetBrains Mono`) e
/// prendono il peso dalle `FontVariation`.
class FontCorrente {
  const FontCorrente._();

  static String famiglia = 'Inter';

  /// Gli otto caratteri disponibili, con il nome che si vede a schermo.
  static const List<String> nomi = [
    'Inter',
    'Manrope',
    'Sora',
    'Space Grotesk',
    'DM Sans',
    'Bebas Neue',
    'Playfair',
    'JetBrains Mono',
  ];

  /// Caratteri con più pesi veri: gli altri usano un peso solo.
  static const Map<String, List<String>> pesi = {
    'Inter': ['200', '300', '400'],
    'Manrope': ['200', '300'],
    'Sora': ['200', '300'],
  };

  /// Caratteri variabili: il peso si chiede con `fontVariations`.
  static const Set<String> variabili = {
    'Space Grotesk',
    'DM Sans',
    'Playfair',
    'JetBrains Mono',
  };

  static bool eVariabile(String famiglia) => variabili.contains(famiglia);

  /// Nome breve per i pulsanti stretti.
  static const Map<String, String> brevi = {
    'Space Grotesk': 'Grotesk',
    'Playfair': 'Playfair',
    'JetBrains Mono': 'Mono',
    'Bebas Neue': 'Bebas',
    'DM Sans': 'DM Sans',
  };

  static String breve(String nome) => brevi[nome] ?? nome;
}
