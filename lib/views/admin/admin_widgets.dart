import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_model.dart';

String adminNumber(BuildContext context, int number) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag())
        .format(number);

String accountStatusLabel(AppLocalizations text, AccountStatus status) =>
    switch (status) {
      AccountStatus.active => text.adminActive,
      AccountStatus.pending => text.statusPending,
      AccountStatus.suspended => text.adminSuspended,
    };

IconData roleIcon(UserRole role) => switch (role) {
      UserRole.farmer => Icons.agriculture_outlined,
      UserRole.advisor => Icons.support_agent_outlined,
      UserRole.facilitator => Icons.groups_outlined,
      UserRole.admin => Icons.admin_panel_settings_outlined,
    };

Color roleColor(UserRole role) => switch (role) {
      UserRole.farmer => AppTheme.deepGreen,
      UserRole.advisor => AppTheme.waterBlue,
      UserRole.facilitator => AppTheme.harvestGold,
      UserRole.admin => AppTheme.jade,
    };

class AdminStatusBadge extends StatelessWidget {
  const AdminStatusBadge(this.status, {super.key});
  final AccountStatus status;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final (ink, fill) = switch (status) {
      AccountStatus.active => (colors.onPrimaryContainer, colors.primaryContainer),
      AccountStatus.pending => (colors.onTertiaryContainer, colors.tertiaryContainer),
      AccountStatus.suspended => (colors.onErrorContainer, colors.errorContainer),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(20)),
      child: Text(accountStatusLabel(text, status),
        maxLines: 1, overflow: TextOverflow.ellipsis,
        style: TextStyle(color: ink, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}

class AdminAvatar extends StatelessWidget {
  const AdminAvatar(this.user, {super.key, this.size = 40});
  final UserModel user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = user.name.trim();
    final initials = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return SizedBox.square(dimension: size, child: DecoratedBox(
      decoration: BoxDecoration(color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(size * .32)),
      child: Center(child: Text(initials, style: TextStyle(
        color: colors.onPrimaryContainer, fontSize: size * .4,
        fontWeight: FontWeight.w800))),
    ));
  }
}

/// A grid that follows the available content width rather than screen width.
class AdminGrid extends StatelessWidget {
  const AdminGrid({super.key, required this.children, this.minWidth = 200,
    this.maxColumns = 4});
  final List<Widget> children;
  final double minWidth;
  final int maxColumns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    const gap = 12.0;
    final columns = ((box.maxWidth + gap) / (minWidth + gap)).floor()
        .clamp(1, maxColumns).toInt();
    final width = (box.maxWidth - (columns - 1) * gap) / columns;
    return Wrap(spacing: gap, runSpacing: gap, children: [
      for (final child in children) SizedBox(width: width, child: child),
    ]);
  });
}

class AdminMetric extends StatelessWidget {
  const AdminMetric({super.key, required this.label, required this.icon,
    required this.tint, this.value, this.loading = false, this.error = false,
    this.onTap});
  final String label;
  final IconData icon;
  final Color tint;
  final int? value;
  final bool loading;
  final bool error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = AppLocalizations.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? Color.lerp(tint, Colors.white, .45)! : tint;
    final primary = tint == AppTheme.deepGreen;
    final foreground = primary ? Colors.white : colors.onSurface;
    final muted = primary ? const Color(0xFFD0E5D1) : colors.onSurfaceVariant;
    return Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias,
      color: primary ? const Color(0xFF164B37)
        : dark ? colors.surface : Color.alphaBlend(tint.withAlpha(17), Colors.white),
      child: InkWell(onTap: onTap, child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 42, height: 42,
              decoration: BoxDecoration(color: primary ? const Color(0xFFD9EDBD) : tint.withAlpha(dark ? 65 : 22),
                borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, color: primary ? const Color(0xFF164B37) : ink, size: 23)),
            const Spacer(),
            if (onTap != null) Icon(Icons.arrow_outward, size: 17, color: muted),
          ]),
          const SizedBox(height: 14),
          if (loading)
            const SizedBox(height: 32, width: 28,
              child: Center(child: SizedBox.square(dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2))))
          else
            Text(value == null || error ? '—' : adminNumber(context, value!),
              style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: foreground),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          if (error) ...[
            const SizedBox(height: 5),
            Text(text.adminUnavailable, style: theme.textTheme.labelSmall?.copyWith(color: colors.error)),
          ],
        ]),
      )),
    );
  }
}

class AdminEmpty extends StatelessWidget {
  const AdminEmpty({super.key, required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 34, color: Theme.of(context).colorScheme.onSurfaceVariant),
      const SizedBox(height: 10),
      Text(label, textAlign: TextAlign.center),
    ]),
  );
}
