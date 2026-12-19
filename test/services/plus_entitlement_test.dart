import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:niyata/services/billing_service.dart';
import 'package:niyata/services/feature_access_service.dart';
import 'package:niyata/services/plus_entitlement_service.dart';

class _FakeEntitlementProvider implements EntitlementProvider {
  Future<EntitlementSnapshot?> Function(String userId)? onFetch;

  @override
  Future<EntitlementSnapshot?> fetchEntitlement({required String userId}) {
    final handler = onFetch;
    if (handler == null) return Future.value(null);
    return handler(userId);
  }
}

void main() {
  test('signed-out state is unknown and not Plus active', () async {
    final service = PlusEntitlementService(
      provider: _FakeEntitlementProvider(),
    );
    addTearDown(service.dispose);

    expect(service.snapshot.status, EntitlementStatus.unknown);
    expect(service.isPlusActive, isFalse);

    final refreshed = await service.refresh(userId: null);
    expect(refreshed.status, EntitlementStatus.unknown);
    expect(service.isPlusActive, isFalse);
  });

  test('signed-in user with free entitlement is never granted Plus', () async {
    final now = DateTime.utc(2026, 12, 19, 12, 0);
    final provider = _FakeEntitlementProvider()
      ..onFetch = (uid) async =>
          EntitlementSnapshot.free(userId: uid, fetchedAt: now);

    final service = PlusEntitlementService(provider: provider, now: () => now);
    addTearDown(service.dispose);

    final snapshot = await service.refresh(userId: 'user-1');
    expect(snapshot.status, EntitlementStatus.free);
    expect(service.isPlusActive, isFalse);
  });

  test('supports active lifetime and expiring entitlements', () async {
    var now = DateTime.utc(2026, 12, 19, 12, 0);
    final provider = _FakeEntitlementProvider()
      ..onFetch = (uid) async => EntitlementSnapshot(
        userId: uid,
        status: EntitlementStatus.active,
        planCode: 'plus_annual',
        expiresAt: now.add(const Duration(hours: 2)),
        fetchedAt: now,
      );

    final service = PlusEntitlementService(provider: provider, now: () => now);
    addTearDown(service.dispose);

    await service.refresh(userId: 'user-1');
    expect(service.isPlusActive, isTrue);

    // After expiry, isPlusActive becomes false even before refresh.
    now = now.add(const Duration(hours: 3));
    expect(service.isPlusActive, isFalse);
  });

  test('uses cached active entitlement offline within TTL only', () async {
    var now = DateTime.utc(2026, 12, 19, 12, 0);
    final provider = _FakeEntitlementProvider()
      ..onFetch = (uid) async => EntitlementSnapshot(
        userId: uid,
        status: EntitlementStatus.active,
        planCode: 'plus_lifetime',
        fetchedAt: now,
      );

    final service = PlusEntitlementService(
      provider: provider,
      now: () => now,
      cacheTtl: const Duration(days: 7),
    );
    addTearDown(service.dispose);

    await service.refresh(userId: 'user-1');
    expect(service.isPlusActive, isTrue);

    // Backend unreachable after 3 days -> cache still valid.
    now = now.add(const Duration(days: 3));
    provider.onFetch = (_) async => throw TimeoutException('Offline');
    await service.refresh(userId: 'user-1');
    expect(service.isPlusActive, isTrue);

    // Backend unreachable after 8 days -> cache expired -> unknown.
    now = now.add(const Duration(days: 5));
    await service.refresh(userId: 'user-1');
    expect(service.snapshot.status, EntitlementStatus.unknown);
    expect(service.isPlusActive, isFalse);
  });

  test('revoked entitlement clears cached active state immediately', () async {
    final now = DateTime.utc(2026, 12, 19, 12, 0);
    final cache = MemoryEntitlementCacheStore();
    final provider = _FakeEntitlementProvider()
      ..onFetch = (uid) async => EntitlementSnapshot(
        userId: uid,
        status: EntitlementStatus.active,
        fetchedAt: now,
      );

    final service = PlusEntitlementService(
      provider: provider,
      cache: cache,
      now: () => now,
    );
    addTearDown(service.dispose);

    await service.refresh(userId: 'user-1');
    expect(await cache.read('user-1'), isNotNull);
    expect(service.isPlusActive, isTrue);

    provider.onFetch = (uid) async => EntitlementSnapshot(
      userId: uid,
      status: EntitlementStatus.revoked,
      fetchedAt: now,
    );
    await service.refresh(userId: 'user-1');
    expect(service.snapshot.status, EntitlementStatus.revoked);
    expect(service.isPlusActive, isFalse);
    expect(await cache.read('user-1'), isNull);
  });

  test('FeatureAccessService respects enforceGating and Plus status', () async {
    final now = DateTime.utc(2026, 12, 19, 12, 0);
    final provider = _FakeEntitlementProvider()
      ..onFetch = (uid) async =>
          EntitlementSnapshot.free(userId: uid, fetchedAt: now);

    final entitlement = PlusEntitlementService(
      provider: provider,
      now: () => now,
    );
    addTearDown(entitlement.dispose);

    // Default (unlocked before payments launch).
    final unlockedGate = FeatureAccessService(entitlementService: entitlement);
    expect(unlockedGate.canAccess(PlusFeature.customClockFont), isTrue);
    expect(unlockedGate.requiresPlus(PlusFeature.customClockFont), isFalse);

    // Enforced mode denies non-Plus users and grants active Plus users.
    final enforcedGate = FeatureAccessService(
      entitlementService: entitlement,
      enforceGating: true,
    );
    await entitlement.refresh(userId: 'user-1');
    expect(enforcedGate.canAccess(PlusFeature.additionalClockLayouts), isFalse);
    expect(
      enforcedGate.requiresPlus(PlusFeature.additionalClockLayouts),
      isTrue,
    );

    provider.onFetch = (uid) async => EntitlementSnapshot(
      userId: uid,
      status: EntitlementStatus.active,
      fetchedAt: now,
    );
    await entitlement.refresh(userId: 'user-1');
    expect(enforcedGate.canAccess(PlusFeature.additionalClockLayouts), isTrue);
    expect(
      enforcedGate.requiresPlus(PlusFeature.additionalClockLayouts),
      isFalse,
    );
  });

  test('UnconfiguredBillingService never grants Plus', () async {
    const billing = UnconfiguredBillingService();
    expect(billing.isAvailable, isFalse);

    final purchase = await billing.startPurchase(planCode: 'plus_lifetime');
    expect(purchase.outcome, BillingOutcome.unavailable);

    final restore = await billing.restorePurchases();
    expect(restore.outcome, BillingOutcome.unavailable);
  });
}
