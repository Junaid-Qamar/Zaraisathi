import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/validators.dart';
import '../../models/user_model.dart';
import 'app_fields.dart';

/// Holds the text of the four profile boxes.
class ProfileControllers {
  ProfileControllers([UserModel? user])
      : name = TextEditingController(text: user?.name),
        phone = TextEditingController(text: user?.phone),
        village = TextEditingController(text: user?.village),
        district = TextEditingController(text: user?.district);

  final TextEditingController name;
  final TextEditingController phone;
  final TextEditingController village;
  final TextEditingController district;

  ProfileDetails get details => ProfileDetails(
        name: name.text,
        phone: phone.text,
        village: village.text,
        district: district.text,
      );

  void dispose() {
    name.dispose();
    phone.dispose();
    village.dispose();
    district.dispose();
  }
}

/// Used by registration, profile completion and profile editing.
class ProfileFields extends StatelessWidget {
  const ProfileFields({super.key, required this.controllers});

  final ProfileControllers controllers;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Column(
      children: [
        AppTextField(
          controller: controllers.name,
          label: text.fullName,
          validator: Validators.required,
        ),
        AppTextField(
          controller: controllers.phone,
          label: text.phone,
          validator: Validators.phone,
          keyboardType: TextInputType.phone,
        ),
        AppTextField(
          controller: controllers.village,
          label: text.village,
          validator: Validators.required,
        ),
        AppTextField(
          controller: controllers.district,
          label: text.district,
          validator: Validators.required,
        ),
      ],
    );
  }
}
