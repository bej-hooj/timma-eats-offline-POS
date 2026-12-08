import 'package:flutter/material.dart';
import 'package:pos_cloud/pos_cloud.dart';
import 'package:pos_core/pos_core.dart';

import 'package:timma_kiosk/design/money_formatter.dart';
import 'package:timma_kiosk/l10n/app_localizations.dart';
import '../state/kiosk_session.dart';
import '../theme/kiosk_scale.dart';
import 'widgets/kiosk_mobile_money_panel.dart';

/// The last screen: a **large calm number** and where to take it.
///
/// It renders [PosOrder.ticketLabelOrNull] — the four-character code assigned
/// instantly and locally at the moment of sale, reset at the Douala day
/// boundary. Deliberately **not** `dailyCode`, which is the kitchen's and is
/// minted by the server: an offline ticket does not have one yet, and a screen
/// that waits on the network to tell a customer where to pay is the whole
/// failure §23 exists to prevent.
///
/// ⚠ The **code**, not the bare number. Owner, 2026-11-23: a ticket called
/// *"1"* or *"2"* is not something a customer can hold on to, and it is the
/// same thing the other borne is calling its first sale.
///
/// **No PII.** The kiosk never collects a name or a phone, and this screen
/// faces the room.
class KioskCounterScreen extends StatelessWidget {
  const KioskCounterScreen({
    required this.placed,
    required this.onDone,
    required this.printState,
    required this.onRetryPrint,
    this.paymentCodes = const <KioskPaymentCode>[],
    super.key,
  });

  final PlacedOrder placed;
  final VoidCallback onDone;

  /// ECOSYSTEM §25.4 — the dashboard's merchant codes; empty = no section.
  final List<KioskPaymentCode> paymentCodes;

  /// What became of this sale's slip. The order is already durable either way;
  /// this line exists so a customer never walks to the counter believing they
  /// are holding a ticket that was never printed.
  final KioskPrintState printState;
  final VoidCallback onRetryPrint;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? code = placed.order.ticketLabelOrNull;

    return ColoredBox(
      color: theme.colorScheme.primary,
      // ⚠ **Everything on this screen has to fit, on whatever the kiosk is
      // mounted on.** Measured on the Samsung: in landscape that device is
      // 411 dp tall and this content overflowed a single column by 336 px,
      // pushing the total, the slip line and *Nouvelle commande* clean off the
      // bottom. The sale itself was fine — the customer simply had no way to
      // see its price or start the next order, and a kiosk customer does not
      // think to scroll.
      //
      // So on a short screen the layout uses the axis it actually has: the
      // number takes the left half and everything else stacks on the right.
      // Stacked vertically it cannot fit at 411 dp however the type is tuned;
      // side by side it fits with room to spare.
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double height = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 800;
          final bool sideBySide =
              height < _stackedNeeds && constraints.maxWidth > height;
          final Widget ticket = _Ticket(
            code: code,
            size: _numberSize(height, sideBySide: sideBySide),
            showCaption: !sideBySide,
          );
          final Widget details = _Details(
            placed: placed,
            printState: printState,
            onRetryPrint: onRetryPrint,
            onDone: onDone,
            paymentCodes: paymentCodes,
            compact: sideBySide && height < _compactBelow,
            crossAxisAlignment: sideBySide
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
          );

          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: Padding(
                padding: const EdgeInsets.all(KioskScale.gapLg),
                child: sideBySide
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Expanded(child: Center(child: ticket)),
                          const SizedBox(width: KioskScale.gapLg),
                          Expanded(child: details),
                        ],
                      )
                    : Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            ticket,
                            const SizedBox(height: KioskScale.gapMd),
                            details,
                          ],
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Roughly what the stacked layout needs before it starts pushing its own
  /// actions off the bottom. Below this the side-by-side layout takes over.
  static const double _stackedNeeds = 620;

  /// Owner, 2026-12-08: *Nouvelle commande* must never need a scroll. With the
  /// MTN box, a 411 dp screen (the Samsung) pushed it off the bottom; below
  /// this height the details column drops « Merci ! » and puts reprint and
  /// *Nouvelle commande* on one row. The GM92 (617 dp) keeps the full layout.
  static const double _compactBelow = 480;

  /// The ticket number's type size for the height this screen actually got.
  ///
  /// It stays the biggest thing on the screen — a customer reads it across a
  /// room — but it is a share of the available height rather than a constant, so
  /// it cannot push the rest of the screen off a short one.
  static double _numberSize(
    double availableHeight, {
    required bool sideBySide,
  }) {
    if (!availableHeight.isFinite || availableHeight <= 0) {
      return KioskScale.counterNumberSize;
    }
    // Side by side the number owns its half, so it can spend more of the height
    // than when it is one item in a stack.
    final double share = availableHeight * (sideBySide ? 0.45 : 0.28);
    return share > KioskScale.counterNumberSize
        ? KioskScale.counterNumberSize
        : (share < 48 ? 48 : share);
  }
}

/// The number a customer shows at the counter, and nothing else.
class _Ticket extends StatelessWidget {
  const _Ticket({
    required this.code,
    required this.size,
    required this.showCaption,
  });

  final String? code;
  final double size;

  /// The stacked layout keeps "Merci !" and "Présentez ce numéro" above the
  /// number; side by side they belong with the rest of the words, so the left
  /// half is the number alone and reads from across the room.
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final Color on = theme.colorScheme.onPrimary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (showCaption) ...<Widget>[
          Text(
            l10n.kioskCounterThanks,
            style: theme.textTheme.headlineLarge?.copyWith(color: on),
          ),
          const SizedBox(height: KioskScale.gap),
          Text(
            l10n.kioskCounterSubtitle,
            style: theme.textTheme.titleLarge?.copyWith(
              color: on.withValues(alpha: 0.8),
            ),
          ),
        ],
        // ⚠ **Say what the big thing IS.** Owner, 2026-11-23: *"the client
        // should clearly understand that the code displayed is the code he
        // should note to pay à la caisse"*. Four characters alone, however
        // large, is a number on a screen — a customer who does not know it is
        // theirs walks to the counter without it.
        Text(
          l10n.kioskCounterCodeLabel,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            color: on.withValues(alpha: 0.85),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: KioskScale.gap),
        // ⚠ **Shrink-to-fit, not just `maxLines: 1`.** [size] was tuned when
        // this was one or two digits and is a share of the screen HEIGHT, so
        // it knows nothing about the width it must fit. Measured on the
        // Samsung's 411 dp landscape: four characters want 490 dp and the
        // side-by-side left half gives 398. A `Text` that does not fit simply
        // lays out at its constraint and cuts the glyph off — no overflow
        // warning, no exception, and a customer reading three characters of a
        // four-character code out at the counter.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              code ?? '—',
              maxLines: 1,
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w800,
                height: 1.1,
                // A four-character code reads better slightly open than a
                // number does; at this weight and size the default tracking
                // crowds the pairs.
                letterSpacing: size * 0.02,
                color: on,
              ),
            ),
          ),
        ),
        // And the instruction, under it: this is the moment the customer is
        // looking at the code, and the only moment they will.
        const SizedBox(height: KioskScale.gap),
        Text(
          l10n.kioskCounterNoteCode.toUpperCase(),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            color: on,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}

/// Where to pay, how much, what happened to the slip, and the way out.
class _Details extends StatelessWidget {
  const _Details({
    required this.placed,
    required this.printState,
    required this.onRetryPrint,
    required this.onDone,
    required this.paymentCodes,
    required this.compact,
    required this.crossAxisAlignment,
  });

  final PlacedOrder placed;
  final KioskPrintState printState;
  final VoidCallback onRetryPrint;
  final VoidCallback onDone;
  final List<KioskPaymentCode> paymentCodes;
  final bool compact;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final Color on = theme.colorScheme.onPrimary;
    final bool stacked = crossAxisAlignment == CrossAxisAlignment.center;
    final Widget newOrder = OutlinedButton(
      onPressed: onDone,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: on, width: 2),
        foregroundColor: on,
      ),
      child: Text(l10n.kioskCounterNewOrder),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: <Widget>[
        if (!stacked && !compact)
          Text(
            l10n.kioskCounterThanks,
            style: theme.textTheme.titleLarge?.copyWith(color: on),
          ),
        Text(
          l10n.kioskCounterTitle,
          textAlign: stacked ? TextAlign.center : TextAlign.start,
          style: theme.textTheme.headlineLarge?.copyWith(color: on),
        ),
        const SizedBox(height: KioskScale.gap),
        Text(
          MoneyFormatter.formatXaf(placed.order.total),
          style: theme.textTheme.titleLarge?.copyWith(
            color: on.withValues(alpha: 0.85),
          ),
        ),
        // Only while money is still owed at the counter: a ticket that is
        // already paid must not invite a second payment.
        if (paymentCodes.isNotEmpty &&
            placed.order.paymentStatus == PosPaymentStatus.unpaid) ...<Widget>[
          const SizedBox(height: KioskScale.gapMd),
          KioskMobileMoneyPanel(
            codes: paymentCodes,
            amount: placed.order.total,
            crossAxisAlignment: crossAxisAlignment,
          ),
        ],
        const SizedBox(height: KioskScale.gapMd),
        _SlipStatus(
          printState: printState,
          onRetryPrint: onRetryPrint,
          showRetry: !compact,
        ),
        const SizedBox(height: KioskScale.gapMd),
        if (compact)
          Wrap(
            spacing: KioskScale.gapMd,
            runSpacing: KioskScale.gap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              newOrder,
              if (printState == KioskPrintState.failed)
                _RetryButton(onRetryPrint: onRetryPrint, iconOnly: true),
            ],
          )
        else
          newOrder,
      ],
    );
  }
}

/// The slip's fate, in one line the customer can act on.
///
/// A successful print says nothing at all: the paper is in their hand and a
/// label confirming it would be noise. Only *printing* and *not printed* are
/// worth screen space, and the failure carries the recovery — reprint — beside
/// the number they can still show at the counter.
class _SlipStatus extends StatelessWidget {
  const _SlipStatus({
    required this.printState,
    required this.onRetryPrint,
    this.showRetry = true,
  });

  final KioskPrintState printState;
  final VoidCallback onRetryPrint;

  /// False on a short screen, where the reprint sits beside *Nouvelle
  /// commande* instead of under this line.
  final bool showRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final Color on = theme.colorScheme.onPrimary;

    switch (printState) {
      case KioskPrintState.none:
      case KioskPrintState.printed:
        return const SizedBox.shrink();

      case KioskPrintState.printing:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: on),
            ),
            const SizedBox(width: KioskScale.gapMd),
            Text(
              l10n.kioskPrintPrinting,
              style: theme.textTheme.titleMedium?.copyWith(color: on),
            ),
          ],
        );

      case KioskPrintState.failed:
        return Column(
          children: <Widget>[
            Text(
              l10n.kioskPrintFailed,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(color: on),
            ),
            if (showRetry) ...<Widget>[
              const SizedBox(height: KioskScale.gap),
              _RetryButton(onRetryPrint: onRetryPrint),
            ],
          ],
        );
    }
  }
}

class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.onRetryPrint, this.iconOnly = false});

  final VoidCallback onRetryPrint;

  /// On a short screen the label does not fit beside *Nouvelle commande*: the
  /// printer icon alone, outlined like its neighbour, with the label kept as
  /// the tooltip and the screen-reader name.
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final Color on = theme.colorScheme.onPrimary;
    if (iconOnly) {
      return IconButton.outlined(
        onPressed: onRetryPrint,
        tooltip: l10n.kioskPrintRetry,
        iconSize: KioskScale.titleSize,
        style: IconButton.styleFrom(
          side: BorderSide(color: on, width: 2),
          foregroundColor: on,
        ),
        icon: Icon(Icons.print_outlined, color: on),
      );
    }
    return TextButton.icon(
      onPressed: onRetryPrint,
      icon: Icon(Icons.print_outlined, color: on),
      label: Text(
        l10n.kioskPrintRetry,
        style: theme.textTheme.titleMedium?.copyWith(color: on),
      ),
    );
  }
}

/// No menu is pinned, so the kiosk has no prices and refuses loudly.
///
/// An empty menu would read as a closed kitchen and send the customer away; a
/// kiosk that says *order at the counter* keeps the sale in the building
/// (plan §K4 rule 5).
class KioskOutOfServiceScreen extends StatelessWidget {
  const KioskOutOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(KioskScale.gapXl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.storefront_outlined,
              size: 120,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: KioskScale.gapXl),
            Text(
              l10n.kioskOutOfServiceTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge,
            ),
            const SizedBox(height: KioskScale.gapMd),
            Text(
              l10n.kioskOutOfServiceBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
