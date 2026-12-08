import 'package:pos_cloud/pos_cloud.dart';

/// What a customer dials to pay a merchant code (owner, 2026-12-08), with the
/// ticket amount already in it.
///
/// The dashboard may type its own string per provider (`dial`, with `{code}`
/// and `{montant}`); when it does not, these defaults apply. They mirror the
/// dashboard's `PaymentCodeProvider::defaultDial` — change both together.
abstract final class PaymentDial {
  /// MTN MoMo "pay a merchant": `*126*4*<code>*<amount>#`.
  static const String mtnDefault = '*126*4*{code}*{montant}#';

  /// No USSD known for the provider: the bare code.
  static const String bareCode = '{code}';

  static String template(KioskPaymentCode code) =>
      code.dial ??
      switch (code.provider) {
        KioskPaymentProvider.mtnMomo => mtnDefault,
        _ => bareCode,
      };

  /// The amount is the ticket total in whole XAF — XAF has no subunit, and a
  /// USSD menu takes digits only.
  static String resolve(KioskPaymentCode code, int amount) =>
      code.fill(template(code), amount);
}
