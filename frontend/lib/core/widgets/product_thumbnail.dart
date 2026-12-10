import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Menampilkan gambar produk (prioritas URL jaringan `imageUrl`, lalu aset lokal,
/// lalu fallback ikon kopi bila belum tersedia).
class ProductThumbnail extends StatelessWidget {
  const ProductThumbnail({
    super.key,
    required this.imagePath,
    this.imageUrl,
    this.borderRadius = 8,
    this.iconSize = 36,
    this.width,
    this.height,
  });

  final String? imagePath;
  final String? imageUrl;
  final double borderRadius;
  final double iconSize;
  final double? width;
  final double? height;

  bool get _hasValidNetworkUrl {
    final trimmed = imageUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.5);
    final targetCacheWidth = width != null && width!.isFinite
        ? (width! * dpr).round().clamp(64, 360)
        : 360;

    final fallback = Center(
      child: Icon(
        Icons.local_cafe_rounded,
        size: iconSize,
        color: AppColors.textSecondary,
      ),
    );

    final assetOrFallback = imagePath != null
        ? Image.asset(
            imagePath!,
            width: width,
            height: height,
            cacheWidth: targetCacheWidth,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          )
        : fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        color: AppColors.surfaceVariant,
        child: _hasValidNetworkUrl
            ? Image.network(
                imageUrl!.trim(),
                width: width,
                height: height,
                cacheWidth: targetCacheWidth,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => assetOrFallback,
              )
            : assetOrFallback,
      ),
    );
  }
}
