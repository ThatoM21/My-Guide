import 'package:flutter/material.dart';

class CatalogImage extends StatelessWidget {
  const CatalogImage({
    super.key,
    required this.source,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
  });

  final String source;
  final double? height;
  final double? width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      height: height,
      width: width,
      color: Colors.grey.shade800,
      child: const Center(
        child: Icon(Icons.image, color: Colors.white54, size: 50),
      ),
    );
    if (source.isEmpty) return fallback;
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return Image.network(
        source,
        height: height,
        width: width,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.asset(
      source,
      height: height,
      width: width,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
