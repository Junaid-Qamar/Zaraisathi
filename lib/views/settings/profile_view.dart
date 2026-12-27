import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/common/text_dialog.dart';
import '../common/privacy_view.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/forms/preference_selectors.dart';
import '../../widgets/forms/profile_fields.dart';

/// Edit name, phone and address. Role and status cannot be changed here.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileControllers _profile =
      ProfileControllers(context.read<AuthViewModel>().profile);

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return FormPage(
      title: text.editProfile,
      formKey: _formKey,
      children: [
        ProfileFields(controllers: _profile),
        SubmitButton(
          label: text.save,
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            runAccountAction(
              context,
              (auth) => auth.updateProfile(_profile.details),
              success: text.saved,
            );
          },
        ),
        const Divider(height: 32),
        const PreferenceSelectors(),
        TextButton(
          onPressed: () => openPrivacy(context),
          child: Text(text.privacyPolicy),
        ),
        TextButton.icon(
          icon: const Icon(Icons.delete_forever),
          label: Text(text.deleteAccount),
          onPressed: () async {
            final password = await askText(context,
                title: text.deleteAccountWarning,
                label: text.password,
                obscure: true);
            if (password == null || !context.mounted) return;
            await runAccountAction(
              context,
              (auth) => auth.deleteAccount(password.$1),
              success: text.accountDeleted,
            );
          },
        ),
      ],
    );
  }
}
