import 'package:flutter/material.dart';

import '../../models/crop_model.dart';

/// Bundled agricultural imagery: available offline and never tied to a
/// farmer's actual field or diagnosis. The existing logo is unchanged.
abstract final class FarmPhotos {
  static const landscape = 'assets/images/photos/punjab_farm.jpg';
  static const aerial = 'assets/images/photos/fields_aerial.jpg';
  static const onboarding = 'assets/images/photos/farmer_onboarding.jpg';
  static const irrigation = 'assets/images/photos/irrigation.jpg';

  static String crop(CropType type) =>
      'assets/images/photos/${type.name}.jpg';
}

/// Decorative photographs should not repeat surrounding accessible labels.
class FarmPhoto extends StatelessWidget {
  const FarmPhoto(
    this.asset, {
    super.key,
    this.width,
    this.height,
    this.radius = 16,
    this.alignment = Alignment.center,
  });

  final String asset;
  final double? width;
  final double? height;
  final double radius;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        asset,
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: alignment,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: height,
          color: colors.primaryContainer,
          alignment: Alignment.center,
          child: Icon(Icons.agriculture_outlined,
              color: colors.onPrimaryContainer),
        ),
      ),
    );
  }
}
