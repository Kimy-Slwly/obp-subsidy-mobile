import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_dimensions.dart';
import '../core/constants/app_typography.dart';
import '../core/localization/language_controller.dart';

/// Displays `receiptPhoto` from Firestore:
/// - If it starts with `"data:image"`, strips the prefix and renders with `Image.memory(base64Decode(...))`
/// - Otherwise falls back to `Image.network(...)`
class ReceiptPhotoImage extends StatelessWidget {
  final String receiptPhoto;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const ReceiptPhotoImage({
    super.key,
    required this.receiptPhoto,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  static Uint8List? decodeDataUri(String uri) {
    final trimmed = uri.trim();
    if (!trimmed.startsWith('data:image')) return null;
    final commaIdx = trimmed.indexOf(',');
    if (commaIdx == -1 || commaIdx + 1 >= trimmed.length) return null;
    try {
      final base64Part = trimmed.substring(commaIdx + 1).replaceAll(RegExp(r'\s+'), '');
      return base64Decode(base64Part);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(AppDimensions.radiusMd);
    final clean = receiptPhoto.trim();

    if (clean.isEmpty) {
      return _buildPlaceholder(context.tr('photo_none'));
    }

    if (clean.startsWith('data:image')) {
      final bytes = decodeDataUri(clean);
      if (bytes == null) {
        return _buildPlaceholder(context.tr('photo_invalid'));
      }
      return ClipRRect(
        borderRadius: radius,
        child: Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          gaplessPlayback: true,
          errorBuilder: (ctx, err, stack) =>
              _buildPlaceholder(ctx.tr('photo_decode_err')),
        ),
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: Image.network(
        clean,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (ctx, err, stack) =>
            _buildPlaceholder(ctx.tr('photo_unavailable')),
      ),
    );
  }

  Widget _buildPlaceholder(String label) {
    return Container(
      width: width ?? double.infinity,
      height: height ?? 140.0,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius:
            borderRadius ?? BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.image_not_supported_outlined,
            color: AppColors.textMuted,
            size: 24.0,
          ),
          const SizedBox(height: 6.0),
          Text(
            label,
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
