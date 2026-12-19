import 'package:flutter/foundation.dart';

/// Outcome of a billing operation before payment provider integration.
enum BillingOutcome { unavailable, cancelled, pendingVerification, failed }

/// Result returned by [BillingService] operations.
///
/// Client billing actions never grant Plus entitlements directly; the trusted
/// backend verifies any purchase and updates the entitlements table.
@immutable
class BillingResult {
  final BillingOutcome outcome;
  final String message;

  const BillingResult({required this.outcome, required this.message});
}

/// Abstract billing boundary for future payment provider integration.
abstract class BillingService {
  bool get isAvailable;

  Future<BillingResult> startPurchase({required String planCode});

  Future<BillingResult> restorePurchases();
}

/// Placeholder billing implementation until a payment provider is approved.
class UnconfiguredBillingService implements BillingService {
  const UnconfiguredBillingService();

  @override
  bool get isAvailable => false;

  @override
  Future<BillingResult> startPurchase({required String planCode}) async {
    return const BillingResult(
      outcome: BillingOutcome.unavailable,
      message: 'Purchases are not enabled yet.',
    );
  }

  @override
  Future<BillingResult> restorePurchases() async {
    return const BillingResult(
      outcome: BillingOutcome.unavailable,
      message: 'Purchase restoration is handled by your Niyata account.',
    );
  }
}
