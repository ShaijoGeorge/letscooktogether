import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

/// Server-authoritative Plus entitlement states.
enum EntitlementStatus { unknown, free, active, expired, revoked }

/// Immutable entitlement snapshot retrieved from the trusted backend.
@immutable
class EntitlementSnapshot {
  final String? userId;
  final EntitlementStatus status;
  final String? planCode;
  final DateTime? expiresAt;
  final DateTime? fetchedAt;

  const EntitlementSnapshot({
    this.userId,
    required this.status,
    this.planCode,
    this.expiresAt,
    this.fetchedAt,
  });

  const EntitlementSnapshot.signedOut()
    : this(status: EntitlementStatus.unknown);

  const EntitlementSnapshot.free({String? userId, DateTime? fetchedAt})
    : this(
        userId: userId,
        status: EntitlementStatus.free,
        fetchedAt: fetchedAt,
      );

  /// Whether this entitlement is currently active relative to [now].
  bool isActiveAt(DateTime now) {
    if (status != EntitlementStatus.active) return false;
    final expiry = expiresAt;
    if (expiry != null && !expiry.isAfter(now)) return false;
    return true;
  }

  /// Whether a cached snapshot is still within the allowed offline grace window.
  bool isCacheValidAt(DateTime now, Duration maxAge) {
    final fetched = fetchedAt;
    if (fetched == null) return false;
    final age = now.difference(fetched);
    if (age.isNegative || age > maxAge) return false;
    final expiry = expiresAt;
    if (expiry != null && !expiry.isAfter(now)) return false;
    return true;
  }

  /// Parses a row returned by Supabase `public.entitlements`.
  factory EntitlementSnapshot.fromRow(
    Map<String, dynamic> row, {
    required DateTime fetchedAt,
  }) {
    final rawStatus = row['status'] as String? ?? 'free';
    final status = switch (rawStatus) {
      'active' => EntitlementStatus.active,
      'expired' => EntitlementStatus.expired,
      'revoked' => EntitlementStatus.revoked,
      _ => EntitlementStatus.free,
    };
    final rawExpiry = row['expires_at'];
    final expiresAt = rawExpiry is String ? DateTime.tryParse(rawExpiry) : null;
    return EntitlementSnapshot(
      userId: row['user_id'] as String?,
      status: status,
      planCode: row['plan_code'] as String?,
      expiresAt: expiresAt,
      fetchedAt: fetchedAt,
    );
  }
}

/// Fetches authoritative Plus entitlement status from the backend.
abstract class EntitlementProvider {
  Future<EntitlementSnapshot?> fetchEntitlement({required String userId});
}

/// Default provider reading the caller's own row from Supabase `entitlements`.
class SupabaseEntitlementProvider implements EntitlementProvider {
  final DateTime Function() _now;
  static const Duration _timeout = Duration(seconds: 8);

  SupabaseEntitlementProvider({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  @override
  Future<EntitlementSnapshot?> fetchEntitlement({
    required String userId,
  }) async {
    final client = SupabaseService.client;
    if (client == null) return null;

    final row = await client
        .from('entitlements')
        .select('user_id, status, plan_code, expires_at')
        .eq('user_id', userId)
        .maybeSingle()
        .timeout(_timeout);

    if (row == null) {
      return EntitlementSnapshot.free(
        userId: userId,
        fetchedAt: _now().toUtc(),
      );
    }
    return EntitlementSnapshot.fromRow(row, fetchedAt: _now().toUtc());
  }
}

/// In-memory/injectable cache interface for offline entitlement grace.
///
/// The cache stores only the last verified server snapshot and expires after
/// [PlusEntitlementService.cacheTtl]; it is never writable as a user preference.
abstract class EntitlementCacheStore {
  Future<EntitlementSnapshot?> read(String userId);
  Future<void> write(EntitlementSnapshot snapshot);
  Future<void> clear();
}

/// Default in-memory cache store scoped to the running app session.
class MemoryEntitlementCacheStore implements EntitlementCacheStore {
  EntitlementSnapshot? _snapshot;

  @override
  Future<EntitlementSnapshot?> read(String userId) async {
    final current = _snapshot;
    if (current == null || current.userId != userId) return null;
    return current;
  }

  @override
  Future<void> write(EntitlementSnapshot snapshot) async {
    _snapshot = snapshot;
  }

  @override
  Future<void> clear() async {
    _snapshot = null;
  }
}

/// Resolves and caches trusted backend Plus entitlement status.
///
/// Authentication alone never grants Plus access.
class PlusEntitlementService extends ChangeNotifier {
  static const Duration defaultCacheTtl = Duration(days: 7);

  final EntitlementProvider _provider;
  final EntitlementCacheStore _cache;
  final DateTime Function() _now;
  final Duration cacheTtl;

  EntitlementSnapshot _snapshot = const EntitlementSnapshot.signedOut();
  bool _isRefreshing = false;
  bool _isDisposed = false;

  PlusEntitlementService({
    EntitlementProvider? provider,
    EntitlementCacheStore? cache,
    DateTime Function()? now,
    this.cacheTtl = defaultCacheTtl,
  }) : _provider = provider ?? SupabaseEntitlementProvider(now: now),
       _cache = cache ?? MemoryEntitlementCacheStore(),
       _now = now ?? DateTime.now;

  EntitlementSnapshot get snapshot => _snapshot;
  bool get isRefreshing => _isRefreshing;
  bool get isPlusActive => _snapshot.isActiveAt(_now().toUtc());

  /// Refreshes entitlement status for [userId], or resets when signed out.
  ///
  /// When the backend is unreachable, falls back to a previously verified
  /// cached snapshot only if it is within [cacheTtl] and not expired.
  Future<EntitlementSnapshot> refresh({required String? userId}) async {
    if (userId == null || userId.isEmpty) {
      await _cache.clear();
      _snapshot = const EntitlementSnapshot.signedOut();
      _notify();
      return _snapshot;
    }

    _isRefreshing = true;
    _notify();

    try {
      final fetched = await _provider.fetchEntitlement(userId: userId);
      final nowUtc = _now().toUtc();

      if (fetched != null) {
        if (fetched.status == EntitlementStatus.revoked ||
            fetched.status == EntitlementStatus.expired) {
          await _cache.clear();
          _snapshot = fetched;
        } else {
          await _cache.write(fetched);
          _snapshot = fetched;
        }
        return _snapshot;
      }

      // Provider returned null (for example, Supabase not initialized):
      // fall back to valid cache if present, otherwise report unknown.
      final cached = await _cache.read(userId);
      if (cached != null && cached.isCacheValidAt(nowUtc, cacheTtl)) {
        _snapshot = cached;
      } else {
        await _cache.clear();
        _snapshot = EntitlementSnapshot(
          userId: userId,
          status: EntitlementStatus.unknown,
        );
      }
      return _snapshot;
    } on PostgrestException catch (e) {
      debugPrint('Entitlement query error: ${e.message}');
      return _fallbackToCache(userId);
    } on TimeoutException {
      return _fallbackToCache(userId);
    } catch (e) {
      debugPrint('Entitlement refresh failed: $e');
      return _fallbackToCache(userId);
    } finally {
      _isRefreshing = false;
      _notify();
    }
  }

  /// Clears the cached and in-memory entitlement state (for example on sign-out).
  Future<void> clear() async {
    await _cache.clear();
    _snapshot = const EntitlementSnapshot.signedOut();
    _notify();
  }

  Future<EntitlementSnapshot> _fallbackToCache(String userId) async {
    final nowUtc = _now().toUtc();
    final cached = await _cache.read(userId);
    if (cached != null && cached.isCacheValidAt(nowUtc, cacheTtl)) {
      _snapshot = cached;
      return _snapshot;
    }
    await _cache.clear();
    _snapshot = EntitlementSnapshot(
      userId: userId,
      status: EntitlementStatus.unknown,
    );
    return _snapshot;
  }

  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
