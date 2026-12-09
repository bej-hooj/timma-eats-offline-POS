import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_cloud/pos_cloud.dart';

/// The branch's operational settings as the borne's screens read them
/// (ECOSYSTEM §25.4–§25.5): merchant codes and the day menu.
///
/// A read-only view over [BranchConfigSync]'s cache. A borne with no cloud
/// credential reads [KioskBranchConfig.empty]: no merchant codes (the ticket
/// screen shows no section) and no day restriction (every dish shows).
class KioskBranchConfig {
  const KioskBranchConfig._(this._sync);

  factory KioskBranchConfig.of(BranchConfigSync sync) =>
      KioskBranchConfig._(sync);

  static const KioskBranchConfig empty = KioskBranchConfig._(null);

  final BranchConfigSync? _sync;

  List<KioskPaymentCode> get paymentCodes =>
      _sync?.paymentCodes() ?? const <KioskPaymentCode>[];

  KioskDayMenu get dayMenu => _sync?.dayMenu() ?? KioskDayMenu.none;

  /// How long settled orders stay on this borne — the dashboard's
  /// « Historique gardé sur la borne », 48 h until the borne has heard it.
  Duration get settledHistory =>
      _sync?.settledHistory() ??
      const Duration(hours: defaultSettledHistoryHours);
}

final Provider<KioskBranchConfig> kioskBranchConfigProvider =
    Provider<KioskBranchConfig>((Ref ref) => KioskBranchConfig.empty);

/// Ticks when a pull changed the merchant codes or the day menu, so the
/// screens that show them rebuild without a restart — the same pattern as
/// `kioskMenuRevisionProvider`. The default never ticks.
final Provider<ValueListenable<int>> kioskConfigRevisionProvider =
    Provider<ValueListenable<int>>((Ref ref) {
      final ValueNotifier<int> never = ValueNotifier<int>(0);
      ref.onDispose(never.dispose);
      return never;
    });
