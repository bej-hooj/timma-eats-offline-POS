import 'package:flutter/material.dart';
import 'package:pos_cloud/pos_cloud.dart';
import 'package:timma_kiosk/design/app_tokens.dart';

import '../../../l10n/app_localizations.dart';
import '../../branch_config/payment_dial.dart';
import '../../theme/kiosk_scale.dart';

/// ECOSYSTEM §25.4 — "no cash? pay with mobile money", under the ticket code.
///
/// Drawn only when the dashboard has at least one ACTIVE merchant code; with
/// none, the caller does not build this at all. Unticking « Afficher sur la
/// borne » in the dashboard therefore hides it within a minute.
///
/// Each code is one instruction (owner, 2026-12-08): a sentence and the string
/// to dial, with the ticket's amount already in it, e.g.
/// « Pour payer par MTN MoMo, composez » / `*126*4*99222549*5500#`.
/// Both are editable per provider in the dashboard; empty means the defaults
/// below (localized sentence, [PaymentDial] string).
///
/// The customer pays from their own phone and shows the confirmation at the
/// counter; the cashier settles the ticket as **cash** — the payment happens
/// outside the system, so nothing here can verify it (owner, 2026-11-25).
class KioskMobileMoneyPanel extends StatelessWidget {
  const KioskMobileMoneyPanel({
    super.key,
    required this.codes,
    required this.amount,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  final List<KioskPaymentCode> codes;

  /// The ticket total in whole XAF, filled into `{montant}`.
  final int amount;
  final CrossAxisAlignment crossAxisAlignment;

  /// Owner, 2026-12-08: "so it gets well seen" — a WHITE card with brand-green
  /// text in the plain heading font (Poppins), standing out from the green
  /// counter screen. The dial string never uses the bubbly display face: `*`,
  /// `4` and `9` must read unambiguously.
  static const Color _card = AppColors.surface;
  static const Color _ink = AppColors.primary;

  /// The sentence when the dashboard left it empty, in the borne's language.
  static String defaultInstruction(AppLocalizations l10n, String provider) =>
      switch (provider) {
        KioskPaymentProvider.mtnMomo => l10n.kioskPayMtnLead,
        _ => l10n.kioskPayOrangeLead,
      };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme text = Theme.of(context).textTheme;
    final TextAlign align = crossAxisAlignment == CrossAxisAlignment.center
        ? TextAlign.center
        : TextAlign.start;
    return Container(
      key: const ValueKey<String>('kiosk-mobile-money'),
      padding: const EdgeInsets.all(KioskScale.gapMd),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(KioskScale.radius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: crossAxisAlignment,
        children: <Widget>[
          for (final (int i, KioskPaymentCode code)
              in codes.indexed) ...<Widget>[
            if (i > 0) const SizedBox(height: KioskScale.gapMd),
            Text(
              code.fill(
                code.instruction ?? defaultInstruction(l10n, code.provider),
                amount,
              ),
              textAlign: align,
              style: text.titleMedium?.copyWith(
                color: _ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                PaymentDial.resolve(code, amount),
                key: ValueKey<String>('kiosk-pay-dial-${code.provider}'),
                textAlign: align,
                maxLines: 1,
                style: text.titleLarge?.copyWith(
                  color: _ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (code.holderName case final String name)
              Text(
                l10n.kioskPayMobileHolder(name),
                textAlign: align,
                style: text.bodyLarge?.copyWith(color: _ink),
              ),
          ],
        ],
      ),
    );
  }
}
