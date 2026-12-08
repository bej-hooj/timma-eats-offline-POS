/// MTN MoMo "pay a merchant" USSD string, with the ticket's amount already in
/// it (owner, 2026-12-08): `*126*4*<merchant code>*<amount>#`.
///
/// The amount is the ticket total in whole XAF — XAF has no subunit, and the
/// USSD menu takes digits only, so no thousands separator and no currency.
abstract final class MtnMomoUssd {
  static const String _prefix = '*126*4*';
  static const String _separator = '*';
  static const String _suffix = '#';

  static String dial({required String merchantCode, required int amount}) =>
      '$_prefix$merchantCode$_separator$amount$_suffix';
}
