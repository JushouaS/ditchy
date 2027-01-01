import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../theme/ditchy_colors.dart';

/// Strict image-loading tiers enforcing memory & scrolling smoothness.
///
/// - [grid300]: `ThumbnailSize.square(300)` for `search_vault` & Trash Review grids.
/// - [deck1080]: `ThumbnailSize(1080, 1920)` for `sweep_deck` cards.
/// - [fullResolution]: Full original resolution ONLY when pinched/zoomed.
enum ScreenshotImageTier {
  grid300,
  deck1080,
  fullResolution;

  bool get isOriginal => this == ScreenshotImageTier.fullResolution;

  ThumbnailSize get thumbnailSize => switch (this) {
    ScreenshotImageTier.grid300 => const ThumbnailSize.square(300),
    ScreenshotImageTier.deck1080 => const ThumbnailSize(1080, 1920),
    ScreenshotImageTier.fullResolution => const ThumbnailSize(2048, 2048),
  };
}

typedef ScreenshotImageOverrideBuilder = Widget Function(
  BuildContext context,
  String assetId,
  ScreenshotImageTier tier,
  BoxFit fit,
);

/// Optional override hook for widget tests (where native `photo_manager`
/// channels are unavailable). In production this remains `null` and renders via
/// [AssetEntityImageProvider].
final screenshotImageOverrideProvider =
    Provider<ScreenshotImageOverrideBuilder?>((ref) => null);

/// Renders a screenshot thumbnail or full-res image using
/// [AssetEntityImageProvider] at the requested [ScreenshotImageTier].
class ScreenshotThumbnail extends ConsumerStatefulWidget {
  const ScreenshotThumbnail({
    required this.assetId,
    required this.tier,
    super.key,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  final String assetId;
  final ScreenshotImageTier tier;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  @override
  ConsumerState<ScreenshotThumbnail> createState() =>
      _ScreenshotThumbnailState();
}

class _ScreenshotThumbnailState extends ConsumerState<ScreenshotThumbnail> {
  Future<AssetEntity?>? _entityFuture;

  @override
  void initState() {
    super.initState();
    _loadIfNeeded();
  }

  @override
  void didUpdateWidget(covariant ScreenshotThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetId != widget.assetId) {
      _entityFuture = null;
      _loadIfNeeded();
    }
  }

  void _loadIfNeeded() {
    if (ref.read(screenshotImageOverrideProvider) != null) {
      return;
    }
    _entityFuture = AssetEntity.fromId(widget.assetId).catchError((_) => null);
  }

  @override
  Widget build(BuildContext context) {
    final overrideBuilder = ref.watch(screenshotImageOverrideProvider);
    Widget content;

    if (overrideBuilder != null) {
      content = overrideBuilder(
        context,
        widget.assetId,
        widget.tier,
        widget.fit,
      );
    } else {
      content = FutureBuilder<AssetEntity?>(
        future: _entityFuture,
        builder: (context, snapshot) {
          final entity = snapshot.data;
          if (entity == null) {
            return _ScreenshotPlaceholder(
              isLoading: snapshot.connectionState == ConnectionState.waiting,
            );
          }

          return Image(
            image: AssetEntityImageProvider(
              entity,
              isOriginal: widget.tier.isOriginal,
              thumbnailSize: widget.tier.thumbnailSize,
            ),
            fit: widget.fit,
            gaplessPlayback: true,
            filterQuality: widget.tier == ScreenshotImageTier.grid300
                ? FilterQuality.low
                : FilterQuality.medium,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded || frame != null) {
                return child;
              }
              return const _ScreenshotPlaceholder(isLoading: true);
            },
            errorBuilder: (context, error, stackTrace) {
              return const _ScreenshotPlaceholder(isLoading: false);
            },
          );
        },
      );
    }

    if (widget.borderRadius != null) {
      return ClipRRect(borderRadius: widget.borderRadius!, child: content);
    }
    return content;
  }
}

class _ScreenshotPlaceholder extends StatelessWidget {
  const _ScreenshotPlaceholder({required this.isLoading});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: DitchyColors.slateRecessed,
      child: Center(
        child: Icon(
          isLoading ? Icons.image_outlined : Icons.broken_image_outlined,
          size: 24,
          color: DitchyColors.textMuted,
        ),
      ),
    );
  }
}

/// Full-screen pinch-to-zoom screenshot inspector loading full resolution ONLY
/// on demand (`ScreenshotImageTier.fullResolution`).
class ScreenshotZoomViewer extends StatelessWidget {
  const ScreenshotZoomViewer({
    required this.assetId,
    required this.headerLabel,
    super.key,
  });

  final String assetId;
  final String headerLabel;

  static Future<void> show(
    BuildContext context, {
    required String assetId,
    required String headerLabel,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) =>
            ScreenshotZoomViewer(assetId: assetId, headerLabel: headerLabel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DitchyColors.obsidian,
      appBar: AppBar(
        backgroundColor: DitchyColors.obsidian,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Close zoom view',
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(
          headerLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      body: SafeArea(
        child: InteractiveViewer(
          minScale: 1.0,
          maxScale: 4.5,
          child: Center(
            child: SizedBox.expand(
              child: ScreenshotThumbnail(
                assetId: assetId,
                tier: ScreenshotImageTier.fullResolution,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
