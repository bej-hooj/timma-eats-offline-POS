import 'package:flutter/material.dart';
import 'package:pos_cloud/pos_cloud.dart';
import 'package:timma_kiosk/design/app_tokens.dart';

import '../../../l10n/app_localizations.dart';
import '../../branch_config/mtn_momo_ussd.dart';
import '../../theme/kiosk_scale.dart';

/// ECOSYSTEM §25.4 — "no cash? pay with mobile money", under the ticket code.
///
/// Drawn only when the dashboard defined at least one active merchant code;
/// with none, the caller does not build this at all — a heading over nothing
/// would send a customer looking for a code that does not exist.
///
/// The customer pays from their own phone and shows the confirmation at the
/// counter; the cashier checks it and settles the ticket as **cash** — the
/// payment happens outside the system, so nothing here or on the server can
/// verify it (owner decision, 2026-11-25).
/// Nothing here touches money: it is information, read from the dashboard.
class KioskMobileMoneyPanel extends StatelessWidget {
  const KioskMobileMoneyPanel({
    super.key,
    required this.codes,
    required this.amount,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  final List<KioskPaymentCode> codes;

  /// The ticket total in whole XAF, dialled into the MTN USSD string.
  final int amount;

  /// Owner, 2026-12-08: "so it gets well seen" — the panel is a WHITE card
  /// with brand-green text in the plain heading font (Poppins), standing out
  /// from the green counter screen and its beige text. The USSD string never
  /// uses the bubbly display face: `*`, `4` and `9` must read unambiguously.
  static const Color _card = AppColors.surface;
  static const Color _ink = AppColors.primary;

  final CrossAxisAlignment crossAxisAlignment;

  static String providerName(AppLocalizations l10n, String provider) =>
      switch (provider) {
        KioskPaymentProvider.mtnMomo => l10n.kioskPayMobileProviderMtn,
        KioskPaymentProvider.orangeMoney => l10n.kioskPayMobileProviderOrange,
        _ => provider,
      };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextTheme text = Theme.of(context).textTheme;
    final TextAlign align = crossAxisAlignment == CrossAxisAlignment.center
        ? TextAlign.center
        : TextAlign.start;
    final bool hasOther = codes.any(
      (KioskPaymentCode c) => c.provider != KioskPaymentProvider.mtnMomo,
    );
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
          // Owner, 2026-12-08: an MTN code reads as ONE instruction with the
          // ticket's amount already in it — no heading, no hint. The heading
          // and hint stay only for the other providers' bare codes.
          if (hasOther) ...<Widget>[
            Text(
              l10n.kioskPayMobileTitle,
              textAlign: align,
              style: text.titleMedium?.copyWith(
                color: _ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: KioskScale.gap),
          ],
          for (final (int i, KioskPaymentCode code)
              in codes.indexed) ...<Widget>[
            if (i > 0) const SizedBox(height: KioskScale.gap),
            if (code.provider == KioskPaymentProvider.mtnMomo) ...<Widget>[
              Text(
                l10n.kioskPayMtnLead,
                textAlign: align,
                style: text.titleMedium?.copyWith(
                  color: _ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  MtnMomoUssd.dial(merchantCode: code.code, amount: amount),
                  key: ValueKey<String>('kiosk-mtn-ussd-${code.code}'),
                  textAlign: align,
                  maxLines: 1,
                  style: text.titleLarge?.copyWith(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ] else
              Text(
                '${providerName(l10n, code.provider)} — '
                '${l10n.kioskPayMobileCode(code.code)}',
                textAlign: align,
                style: text.titleLarge?.copyWith(color: _ink),
              ),
            if (code.holderName case final String name)
              Text(
                l10n.kioskPayMobileHolder(name),
                textAlign: align,
                style: text.bodyLarge?.copyWith(color: _ink),
              ),
          ],
          if (hasOther) ...<Widget>[
            const SizedBox(height: KioskScale.gap),
            Text(
              l10n.kioskPayMobileHint,
              textAlign: align,
              style: text.bodyMedium?.copyWith(color: _ink),
            ),
          ],
        ],
      ),
    );
  }
}
