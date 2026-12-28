import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';

/// Branded mobile chrome without changing the route or account actions.
class WorkspaceToolbarTitle extends StatelessWidget {
  const WorkspaceToolbarTitle(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Row(children: [
    Image.asset('assets/logo.png', width: 28, height: 28),
    const SizedBox(width: 8),
    Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
  ]);
}

const workspaceMobileBarStyle = TextStyle(
  color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700,
);
const workspaceMobileBarOverlay = SystemUiOverlayStyle.light;
const workspaceMobileBarBackground = AppColors.forest;
