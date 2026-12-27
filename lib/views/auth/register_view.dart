import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/validators.dart';
import '../../models/user_model.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/auth_page.dart';
import '../../widgets/forms/profile_fields.dart';

/// Farmer registration, and advisor or facilitator applications.
class RegisterView extends StatefulWidget {
  const RegisterView({super.key, required this.role});

  final UserRole role;

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _profile = ProfileControllers();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _profile.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    runAccountAction(
      context,
      (auth) => auth.register(
        email: _email.text,
        password: _password.text,
        details: _profile.details,
        role: widget.role,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return AuthPage(
      signUp: true,
      professional: widget.role != UserRole.farmer,
      subtitle: widget.role == UserRole.farmer ? text.signUpSubtitle : text.partnerSubtitle,
      title: switch (widget.role) {
        UserRole.advisor => text.applyAdvisor,
        UserRole.facilitator => text.applyFacilitator,
        _ => text.signUpTitle,
      },
      formKey: _formKey,
      children: [
        ProfileFields(controllers: _profile),
        AppTextField(
          controller: _email,
          label: text.email,
          validator: Validators.email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          prefixIcon: Icons.mail_outline,
        ),
        PasswordField(
          controller: _password,
          label: text.password,
          validator: Validators.newPassword,
          autofillHints: const [AutofillHints.newPassword],
        ),
        PasswordField(
          controller: _confirm,
          label: text.confirmPassword,
          validator: (value) =>
              Validators.confirmPassword(value, _password.text),
        ),
        SubmitButton(label: text.createAccount, onPressed: _submit),
      ],
    );
  }
}
