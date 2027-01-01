import 'dart:typed_data';

/// Normalized cross-platform photo gallery permission level.
enum GalleryAccessLevel {
  unknown,
  denied,
  permanentlyDenied,
  limited,
  authorized;

  bool get canReadScreenshots =>
      this == GalleryAccessLevel.authorized ||
      this == GalleryAccessLevel.limited;

  bool get isLimitedAccess => this == GalleryAccessLevel.limited;
}

/// Lifecycle phase of the foreground-first delta sync and throttled OCR engine.
enum IndexingPhase {
  idle,
  permissionRequired,
  discovering,
  indexing,
  pausedLowBattery,
  completed,
  error,
}

/// Immutable snapshot of the indexing pipeline exposed to Dashboard, Vault,
/// Onboarding, and Sweep Deck via Riverpod.
class IndexingState {
  const IndexingState({
    this.accessLevel = GalleryAccessLevel.unknown,
    this.phase = IndexingPhase.idle,
    this.totalDiscovered = 0,
    this.indexedCount = 0,
    this.pendingCount = 0,
    this.deferredIcloudCount = 0,
    this.failedCount = 0,
    this.batteryLevel,
    this.lastSyncedAt,
    this.errorMessage,
  });

  static const int firstSweepReadyThreshold = 20;

  final GalleryAccessLevel accessLevel;
  final IndexingPhase phase;
  final int totalDiscovered;
  final int indexedCount;
  final int pendingCount;
  final int deferredIcloudCount;
  final int failedCount;
  final int? batteryLevel;
  final DateTime? lastSyncedAt;
  final String? errorMessage;

  bool get isLimitedAccess => accessLevel.isLimitedAccess;

  bool get isSyncing =>
      phase == IndexingPhase.discovering || phase == IndexingPhase.indexing;

  /// Foreground-first UX milestone: users can start sweeping as soon as the
  /// first 20 screenshots are indexed (or all screenshots when library < 20).
  bool get isReadyToSweep =>
      indexedCount >= firstSweepReadyThreshold ||
      (phase == IndexingPhase.completed && totalDiscovered > 0) ||
      (indexedCount > 0 && pendingCount == 0);

  double get progress {
    if (totalDiscovered <= 0) {
      return phase == IndexingPhase.completed ? 1.0 : 0.0;
    }
    final completed = indexedCount + deferredIcloudCount + failedCount;
    return (completed / totalDiscovered).clamp(0.0, 1.0);
  }

  IndexingState copyWith({
    GalleryAccessLevel? accessLevel,
    IndexingPhase? phase,
    int? totalDiscovered,
    int? indexedCount,
    int? pendingCount,
    int? deferredIcloudCount,
    int? failedCount,
    int? batteryLevel,
    DateTime? lastSyncedAt,
    String? errorMessage,
    bool clearError = false,
  }) {
    return IndexingState(
      accessLevel: accessLevel ?? this.accessLevel,
      phase: phase ?? this.phase,
      totalDiscovered: totalDiscovered ?? this.totalDiscovered,
      indexedCount: indexedCount ?? this.indexedCount,
      pendingCount: pendingCount ?? this.pendingCount,
      deferredIcloudCount: deferredIcloudCount ?? this.deferredIcloudCount,
      failedCount: failedCount ?? this.failedCount,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Platform-agnostic handle for a discovered screenshot asset.
///
/// Decouples the OCR queue and delta-sync engine from `photo_manager`'s
/// concrete `AssetEntity` so extreme libraries (1,500+ items), iCloud offload
/// flows, and external edits can be exhaustively unit-tested without hardware.
abstract class DiscoveredScreenshotAsset {
  String get assetId;
  DateTime get createdAt;
  int get fileSizeBytes;
  String? get relativePath;

  /// Checks whether full image bytes are already on local storage (iOS iCloud
  /// offload guard). Must return quickly without initiating network downloads.
  Future<bool> isLocallyAvailable();

  /// Resolves the local file size in bytes lazily during OCR processing (never
  /// triggers an iCloud download when offloaded).
  Future<int> resolveLocalFileSizeBytes() async => fileSizeBytes;

  /// Returns a local filesystem path when [isLocallyAvailable] is `true`.
  Future<String?> readLocalFilePath();

  /// Reads a locally cached thumbnail (default 1024×1024) for iCloud-offloaded
  /// screenshots without blocking on network downloads.
  Future<Uint8List?> readCachedThumbnailBytes({int maxDimension = 1024});
}
