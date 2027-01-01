import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/indexing_models.dart';
import '../screenshot_album_matcher.dart';

/// Cross-platform gallery adapter isolating `photo_manager` for clean testing
/// and strict Screenshots-only discovery.
abstract class GallerySource {
  /// Checks current permission state without prompting the user.
  Future<GalleryAccessLevel> checkPermission();

  /// Requests OS gallery permission (image-only on Android, readWrite on iOS).
  Future<GalleryAccessLevel> requestPermission();

  /// Opens the native limited-access picker (iOS PHPhotoLibrary / Android 14+
  /// `READ_MEDIA_VISUAL_USER_SELECTED` photo picker).
  Future<void> presentLimitedPicker();

  /// Deep-links into the OS App Settings page (for permanently denied flows).
  Future<void> openAppSettings();

  /// Streams discovered screenshots newest-first in pages strictly from the
  /// device's Screenshots album(s).
  Stream<List<DiscoveredScreenshotAsset>> discoverScreenshotPages({
    int pageSize = 200,
  });

  /// Deletes the provided platform asset IDs in ONE single OS batch dialog.
  ///
  /// Returns the exact list of IDs confirmed deleted by the OS (empty when the
  /// user cancels the confirmation prompt).
  Future<List<String>> deleteAssetsByIds(List<String> assetIds);
}

/// Production `photo_manager` implementation supporting Android OEMs and iOS
/// `smartAlbumScreenshots`.
class PhotoManagerGallerySource implements GallerySource {
  const PhotoManagerGallerySource({
    this.icloudThumbnailTimeout = const Duration(seconds: 2),
  });

  final Duration icloudThumbnailTimeout;

  static const PermissionRequestOption _permissionOption =
      PermissionRequestOption(
        iosAccessLevel: IosAccessLevel.readWrite,
        androidPermission: AndroidPermission(
          type: RequestType.image,
          mediaLocation: false,
        ),
      );

  @override
  Future<GalleryAccessLevel> checkPermission() async {
    try {
      final state = await PhotoManager.getPermissionState(
        requestOption: _permissionOption,
      );
      return mapPermissionState(state);
    } on MissingPluginException {
      return GalleryAccessLevel.unknown;
    }
  }

  @override
  Future<GalleryAccessLevel> requestPermission() async {
    try {
      final state = await PhotoManager.requestPermissionExtend(
        requestOption: _permissionOption,
      );
      return mapPermissionState(state);
    } on MissingPluginException {
      return GalleryAccessLevel.denied;
    }
  }

  @override
  Future<void> presentLimitedPicker() async {
    await PhotoManager.presentLimited(type: RequestType.image);
  }

  @override
  Future<void> openAppSettings() async {
    await PhotoManager.openSetting();
  }

  @override
  Stream<List<DiscoveredScreenshotAsset>> discoverScreenshotPages({
    int pageSize = 200,
  }) async* {
    final albums = await _findScreenshotAlbums();
    if (albums.isEmpty) {
      return;
    }

    final seenIds = <String>{};

    for (final album in albums) {
      final totalCount = await album.assetCountAsync;
      if (totalCount <= 0) {
        continue;
      }

      for (var start = 0; start < totalCount; start += pageSize) {
        final end = (start + pageSize) > totalCount
            ? totalCount
            : (start + pageSize);
        final entities = await album.getAssetListRange(start: start, end: end);
        if (entities.isEmpty) {
          break;
        }

        final pageAssets = <DiscoveredScreenshotAsset>[];
        for (final entity in entities) {
          if (entity.type != AssetType.image) {
            continue;
          }
          if (!seenIds.add(entity.id)) {
            continue;
          }
          if (Platform.isAndroid &&
              !ScreenshotAlbumMatcher.isAllowedAndroidAssetRelativePath(
                entity.relativePath,
              )) {
            continue;
          }

          pageAssets.add(
            _PhotoManagerScreenshotAsset(
              entity: entity,
              thumbnailTimeout: icloudThumbnailTimeout,
            ),
          );
        }

        if (pageAssets.isNotEmpty) {
          yield pageAssets;
        }
      }
    }
  }

  @override
  Future<List<String>> deleteAssetsByIds(List<String> assetIds) async {
    if (assetIds.isEmpty) {
      return const <String>[];
    }
    return PhotoManager.editor.deleteWithIds(assetIds);
  }

  Future<List<AssetPathEntity>> _findScreenshotAlbums() async {
    final filterOption = FilterOptionGroup(
      orders: const <OrderOption>[
        OrderOption(type: OrderOptionType.createDate, asc: false),
      ],
    );

    if (Platform.isIOS) {
      final iosPaths = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        hasAll: false,
        filterOption: filterOption,
        pathFilterOption: const PMPathFilter(
          darwin: PMDarwinPathFilter(
            type: <PMDarwinAssetCollectionType>[
              PMDarwinAssetCollectionType.smartAlbum,
            ],
            subType: <PMDarwinAssetCollectionSubtype>[
              PMDarwinAssetCollectionSubtype.smartAlbumScreenshots,
            ],
          ),
        ),
      );
      return iosPaths
          .where(ScreenshotAlbumMatcher.isIosScreenshotsAlbum)
          .toList(growable: false);
    }

    // Android OEM Screenshots discovery via relativePath + album name fallback.
    final androidPaths = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      hasAll: false,
      filterOption: filterOption,
    );

    final matched = <AssetPathEntity>[];
    for (final path in androidPaths) {
      if (path.isAll) {
        continue;
      }
      final count = await path.assetCountAsync;
      if (count <= 0) {
        continue;
      }
      final sample = await path.getAssetListRange(start: 0, end: 1);
      final sampleRelativePath = sample.isNotEmpty
          ? sample.first.relativePath
          : null;

      if (ScreenshotAlbumMatcher.isAndroidScreenshotsAlbum(
        albumName: path.name,
        sampleRelativePath: sampleRelativePath,
        isAll: path.isAll,
      )) {
        matched.add(path);
      }
    }
    return matched;
  }

  /// Maps `photo_manager`'s [PermissionState] (covering both iOS and Android
  /// 14+ partial access) into Ditchy's [GalleryAccessLevel].
  static GalleryAccessLevel mapPermissionState(
    PermissionState state, {
    bool wasPreviouslyRequested = false,
  }) {
    return switch (state) {
      PermissionState.authorized => GalleryAccessLevel.authorized,
      PermissionState.limited => GalleryAccessLevel.limited,
      PermissionState.restricted => GalleryAccessLevel.permanentlyDenied,
      PermissionState.denied =>
        wasPreviouslyRequested
            ? GalleryAccessLevel.permanentlyDenied
            : GalleryAccessLevel.denied,
      PermissionState.notDetermined => GalleryAccessLevel.denied,
    };
  }
}

class _PhotoManagerScreenshotAsset implements DiscoveredScreenshotAsset {
  _PhotoManagerScreenshotAsset({
    required this.entity,
    required this.thumbnailTimeout,
  });

  final AssetEntity entity;
  final Duration thumbnailTimeout;
  int _cachedSizeBytes = 0;

  @override
  String get assetId => entity.id;

  @override
  DateTime get createdAt => entity.createDateTime;

  @override
  int get fileSizeBytes => _cachedSizeBytes;

  @override
  String? get relativePath => entity.relativePath;

  @override
  Future<bool> isLocallyAvailable() => entity.isLocallyAvailable();

  @override
  Future<int> resolveLocalFileSizeBytes() async {
    if (_cachedSizeBytes > 0) {
      return _cachedSizeBytes;
    }
    try {
      final local = await entity.isLocallyAvailable();
      if (!local) {
        return 0;
      }
      final file = await entity.file;
      if (file != null && await file.exists()) {
        _cachedSizeBytes = await file.length();
        return _cachedSizeBytes;
      }
    } on Exception {
      // Non-fatal fallback.
    }
    return 0;
  }

  @override
  Future<String?> readLocalFilePath() async {
    final file = await entity.file;
    if (file != null && _cachedSizeBytes == 0) {
      try {
        if (await file.exists()) {
          _cachedSizeBytes = await file.length();
        }
      } on Exception {
        // Ignore stat failures.
      }
    }
    return file?.path;
  }

  @override
  Future<Uint8List?> readCachedThumbnailBytes({int maxDimension = 1024}) async {
    final cancelToken = PMCancelToken();
    try {
      return await entity
          .thumbnailDataWithSize(
            ThumbnailSize(maxDimension, maxDimension),
            format: ThumbnailFormat.jpeg,
            quality: 85,
            cancelToken: cancelToken,
          )
          .timeout(thumbnailTimeout);
    } on TimeoutException {
      await cancelToken.cancelRequest();
      return null;
    } on Exception {
      return null;
    }
  }
}
