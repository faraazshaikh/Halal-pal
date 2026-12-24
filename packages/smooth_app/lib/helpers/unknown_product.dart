/// What the app says about a barcode it has no information on.
///
/// Texts are hardcoded in English on purpose (personal fork).
abstract final class UnknownProduct {
  static const String title = 'Not in the database';
  static const String advice = 'Check the pack yourself';
  static const String text =
      'Open Food Facts has no details for this barcode, so Halal Pal cannot '
      'check it. Read the ingredient list on the pack.';
  static const String addButton = 'Add to Open Food Facts';
}
