import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Shared navigation appearance. Kept separate from the routing and access
/// checks so visual changes cannot grant access to a protected workspace.
class WorkspaceRail extends StatelessWidget {
  const WorkspaceRail({super.key, required this.child});
  final Widget child;

  static const background = AppColors.forest;
  static const subtle = Color(0xFFB5CABB);
  static const active = Color(0xFF287945);

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return Theme(data: base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
      iconTheme: const IconThemeData(color: subtle),
      dividerTheme: const DividerThemeData(color: Color(0xFF34584A), thickness: 1),
      listTileTheme: ListTileThemeData(
        selectedColor: Colors.white,
        selectedTileColor: active,
        textColor: Colors.white,
        iconColor: subtle,
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
    ), child: Material(color: background, child: child));
  }
}
