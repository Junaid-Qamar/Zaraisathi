import 'package:flutter/material.dart';

import 'farm_photos.dart';

/// An edge-to-edge photograph, cropped to fit a responsive content panel.
class ImageBanner extends StatelessWidget {
  const ImageBanner(this.asset, {super.key, this.height = 150});

  final String asset;
  final double height;

  @override
  Widget build(BuildContext context) => FarmPhoto(
        asset,
        width: double.infinity,
        height: height,
        radius: 22,
      );
}
