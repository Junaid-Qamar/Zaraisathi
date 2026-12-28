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
  const ProfileFields({super.key, required this.controllers, this.responsive = false});

  final ProfileControllers controllers;
  final bool responsive;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final fields = <Widget>[
        AppTextField(
          controller: controllers.name,
          label: text.fullName,
          prefixIcon: responsive ? Icons.person_outline : null,
          validator: Validators.required,
        ),
        AppTextField(
          controller: controllers.phone,
          label: text.phone,
          prefixIcon: responsive ? Icons.phone_outlined : null,
          validator: Validators.phone,
          keyboardType: TextInputType.phone,
        ),
        AppTextField(
          controller: controllers.village,
          label: text.village,
          prefixIcon: responsive ? Icons.holiday_village_outlined : null,
          validator: Validators.required,
        ),
        AppTextField(
          controller: controllers.district,
          label: text.district,
          prefixIcon: responsive ? Icons.location_on_outlined : null,
          validator: Validators.required,
        ),
      ];
    if (!responsive) return Column(children: fields);
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < 460) return Column(children: fields);
      return Column(children: [
        for (var i = 0; i < fields.length; i += 2)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: fields[i]), const SizedBox(width: 12), Expanded(child: fields[i + 1]),
          ]),
      ]);
    });
  }
}
