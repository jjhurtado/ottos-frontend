/// Upper case without the Spanish accents, for searching. It folds only the
/// precomposed upper-case letters; a name typed with a combining accent
/// (`e` + U+0301) does not match the plain letter, the same limit as the backend.
String foldForSearch(String text) {
  const plain = {'Á': 'A', 'É': 'E', 'Í': 'I', 'Ó': 'O', 'Ú': 'U', 'Ü': 'U', 'Ñ': 'N'};
  return text.toUpperCase().split('').map((char) => plain[char] ?? char).join();
}
