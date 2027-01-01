import 'package:photo_manager/photo_manager.dart';

/// Cross-platform Screenshots-only album matching rules.
///
/// Guarantees Ditchy ONLY scans the user's Screenshots album(s) and NEVER
/// touches Camera, DCIM/Camera, WhatsApp, Downloads, or Recents albums.
abstract final class ScreenshotAlbumMatcher {
  /// Localized Android OEM folder names for screenshots when `relativePath`
  /// does not contain the English substring `screenshots`.
  static const Set<String> _localizedScreenshotNames = <String>{
    'screenshots',
    'screenshot',
    'screen shots',
    'capturas de pantalla',
    'capturas',
    "captures d'écran",
    "captures d'ecran",
    'bildschirmfotos',
    'schermate',
    'capturas de tela',
    'schermafbeeldingen',
    'zrzuty ekranu',
    'ekran görüntüleri',
    'скриншоты',
    'снимки экрана',
    'スクリーンショット',
    '스크린샷',
    '截屏',
    '屏幕截图',
    '螢幕截圖',
    'tangkapan layar',
  };

  /// Explicitly forbidden non-screenshot directories to double-guard against
  /// ever indexing camera rolls or messaging media.
  static const Set<String> _blockedAlbumNames = <String>{
    'camera',
    'dcim',
    'recent',
    'recents',
    'all',
    'all photos',
    'downloads',
    'download',
    'whatsapp images',
    'telegram',
    'instagram',
    'selfies',
    'favorites',
  };

  /// iOS matcher: strictly accepts Apple's native `smartAlbumScreenshots`
  /// subtype (`PHAssetCollectionSubtypeSmartAlbumScreenshots`).
  static bool isIosScreenshotsAlbum(AssetPathEntity path) {
    if (path.isAll) {
      return false;
    }
    return path.albumTypeEx?.darwin?.subtype ==
        PMDarwinAssetCollectionSubtype.smartAlbumScreenshots;
  }

  /// Android matcher across OEMs (`DCIM/Screenshots`, `Pictures/Screenshots`,
  /// Samsung, Pixel, Xiaomi, OnePlus, and localized OEM folders).
  ///
  /// 1. Never matches the virtual `All`/`Recents` album (`isAll == true`).
  /// 2. Primary signal: `sampleRelativePath` contains `screenshots`
  ///    (case-insensitive, slash-normalized) and does NOT point into `camera`.
  /// 3. Fallback signal: exact match against known localized Screenshots album
  ///    names when `sampleRelativePath` is null/empty or localized.
  static bool isAndroidScreenshotsAlbum({
    required String albumName,
    String? sampleRelativePath,
    bool isAll = false,
  }) {
    if (isAll) {
      return false;
    }

    final normalizedPath = _normalizePath(sampleRelativePath);
    if (normalizedPath != null) {
      if (_isBlockedRelativePath(normalizedPath)) {
        return false;
      }
      if (normalizedPath.contains('screenshots') ||
          normalizedPath.contains('screenshot')) {
        return true;
      }
    }

    final normalizedName = albumName.trim().toLowerCase();
    if (normalizedName.isEmpty || _blockedAlbumNames.contains(normalizedName)) {
      return false;
    }

    return _localizedScreenshotNames.contains(normalizedName);
  }

  /// Per-asset belt-and-suspenders guard on Android to reject any non-screenshot
  /// camera asset even if an OEM merges albums unexpectedly.
  static bool isAllowedAndroidAssetRelativePath(String? relativePath) {
    final normalized = _normalizePath(relativePath);
    if (normalized == null) {
      return true;
    }
    return !_isBlockedRelativePath(normalized);
  }

  static String? _normalizePath(String? path) {
    if (path == null) {
      return null;
    }
    final cleaned = path.replaceAll('\\', '/').trim().toLowerCase();
    return cleaned.isEmpty ? null : cleaned;
  }

  static bool _isBlockedRelativePath(String normalizedPath) {
    // Reject DCIM/Camera (or /camera/) explicitly while allowing DCIM/Screenshots.
    final segments = normalizedPath
        .split('/')
        .where((segment) => segment.isNotEmpty)
        .toList(growable: false);
    if (segments.contains('screenshots') || segments.contains('screenshot')) {
      return false;
    }
    return segments.contains('camera') ||
        segments.contains('whatsapp') ||
        segments.contains('telegram') ||
        segments.contains('instagram');
  }
}
