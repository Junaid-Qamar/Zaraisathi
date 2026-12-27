import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/validators.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/form_page.dart';

class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key});

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return FormPage(
      title: text.changePassword,
      formKey: _formKey,
      children: [
        PasswordField(
          controller: _current,
          label: text.currentPassword,
          validator: Validators.required,
        ),
        PasswordField(
          controller: _next,
          label: text.newPassword,
          validator: Validators.newPassword,
        ),
        PasswordField(
          controller: _confirm,
          label: text.confirmPassword,
          validator: (value) => Validators.confirmPassword(value, _next.text),
        ),
        SubmitButton(
          label: text.save,
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            runAccountAction(
              context,
              (auth) => auth.changePassword(_current.text, _next.text),
              success: text.saved,
            );
          },
        ),
      ],
    );
  }
}
