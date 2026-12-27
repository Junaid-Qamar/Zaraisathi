import 'package:flutter/material.dart';

import 'login_view.dart';

/// Open directly at the sign-in experience instead of a separate role menu.
class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context) => const LoginView();
}
