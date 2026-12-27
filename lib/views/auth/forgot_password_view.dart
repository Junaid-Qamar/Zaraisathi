import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/validators.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/form_page.dart';

/// Firebase emails a link; the new password is chosen on Firebase's page.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return FormPage(
      title: text.forgotPassword,
      formKey: _formKey,
      children: [
        AppTextField(
          controller: _email,
          label: text.email,
          validator: Validators.email,
          keyboardType: TextInputType.emailAddress,
        ),
        SubmitButton(
          label: text.sendResetLink,
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            runAccountAction(
              context,
              (auth) => auth.sendPasswordReset(_email.text),
              success: text.resetSent,
            );
          },
        ),
      ],
    );
  }
}
