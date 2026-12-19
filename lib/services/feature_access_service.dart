import 'plus_entitlement_service.dart';

/// Features controlled by the central Plus entitlement gate.
enum PlusFeature {
  customClockFont,
  customAppFont,
  customClockScale,
  customLetterSpacing,
  additionalClockLayouts,
  hideWordmark,
  savedPresets,
  additionalDateFormats,
  futureProductivityFeatures,
}

/// Centralized access checker for Free and Plus features.
///
/// While [enforceGating] is `false`, existing features remain unlocked so
/// enforcement can be enabled cleanly when payments launch.
class FeatureAccessService {
  final PlusEntitlementService _entitlementService;
  final bool enforceGating;

  const FeatureAccessService({
    required PlusEntitlementService entitlementService,
    this.enforceGating = false,
  }) : _entitlementService = entitlementService;

  bool get isPlusActive => _entitlementService.isPlusActive;

  bool canAccess(PlusFeature feature) {
    if (!enforceGating) return true;
    return _entitlementService.isPlusActive;
  }

  bool requiresPlus(PlusFeature feature) =>
      enforceGating && !canAccess(feature);
}
