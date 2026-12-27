import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../widgets/common/account_actions.dart';
import '../../widgets/forms/app_fields.dart';
import '../../widgets/forms/form_page.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    // On success the router moves to the right screen by itself.
    runAccountAction(
      context,
      (auth) => auth.signIn(_email.text, _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return FormPage(
      title: text.login,
      formKey: _formKey,
      children: [
        AppTextField(
          controller: _email,
          label: text.email,
          validator: Validators.email,
          keyboardType: TextInputType.emailAddress,
        ),
        PasswordField(
          controller: _password,
          label: text.password,
          validator: Validators.required,
        ),
        SubmitButton(label: text.login, onPressed: _submit),
        TextButton(
          onPressed: () => context.goNamed(AppRoutes.forgotPassword),
          child: Text(text.forgotPassword),
        ),
      ],
    );
  }
}
