import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../search/presentation/search_providers.dart';

/// Product thumbnail: the user's own photo -> image from the offline pack
/// -> network image (cached on disk) -> branded placeholder.
class ProductImage extends ConsumerWidget {
  const ProductImage({
    super.key,
    required this.barcode,
    this.imageUrl,
    this.photoPath,
    this.size = 48,
    this.radius = 12,
  });

  final String? barcode;
  final String? imageUrl;
  final String? photoPath;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final barcode = this.barcode;
    final bundled = barcode == null
        ? null
        : ref.watch(bundledImageProvider(barcode));
    final bytes = bundled?.value;
    final placeholder = _Placeholder(size: size);

    final Widget child;
    if (photoPath != null) {
      child = Image.file(
        File(photoPath!),
        fit: BoxFit.cover,
        cacheWidth: (size * 3).round(),
        errorBuilder: (_, _, _) => placeholder,
      );
    } else if (bytes != null) {
      child = Image.memory(
        bytes,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else if (bundled != null && bundled.isLoading) {
      child = placeholder;
    } else if (imageUrl != null) {
      child = CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.contain,
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => placeholder,
      );
    } else {
      child = placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        child: child,
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.brandGradient),
      alignment: Alignment.center,
      child: Icon(
        Icons.shopping_basket_outlined,
        color: Colors.white,
        size: size * 0.45,
      ),
    );
  }
}
