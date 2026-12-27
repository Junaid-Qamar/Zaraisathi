import 'package:flutter/material.dart';

/// A rounded illustration, cropped to fit its space.
class ImageBanner extends StatelessWidget {
  const ImageBanner(this.asset, {super.key, this.height = 150});

  final String asset;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Image.asset(asset,
          height: height, width: double.infinity, fit: BoxFit.cover),
    );
  }
}
