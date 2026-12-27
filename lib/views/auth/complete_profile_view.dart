import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/messages.dart';
import '../../models/user_model.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/forms/profile_fields.dart';

/// Recovery screen: the account exists but its profile was never saved.
class CompleteProfileView extends StatefulWidget {
  const CompleteProfileView({super.key});

  @override
  State<CompleteProfileView> createState() => _CompleteProfileViewState();
}

class _CompleteProfileViewState extends State<CompleteProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _profile = ProfileControllers();
  UserRole _role = UserRole.farmer;

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return FormPage(
      title: text.completeProfile,
      formKey: _formKey,
      children: [
        ProfileFields(controllers: _profile),
        DropdownButtonFormField<UserRole>(
          initialValue: _role,
          decoration: InputDecoration(labelText: text.accountType),
          items: [
            for (final role in UserRole.values)
              if (role != UserRole.admin)
                DropdownMenuItem(value: role, child: Text(text.role(role))),
          ],
          onChanged: (role) => _role = role ?? UserRole.farmer,
        ),
        const SizedBox(height: 16),
        SubmitButton(
          label: text.save,
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            runAccountAction(
              context,
              (auth) => auth.completeProfile(_profile.details, _role),
            );
          },
        ),
        TextButton(
          onPressed: () => confirmSignOut(context),
          child: Text(text.logout),
        ),
      ],
    );
  }
}
