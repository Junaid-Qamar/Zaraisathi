import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../viewmodels/settings_viewmodel.dart';
import '../../views/common/privacy_view.dart';
import '../common/brand_header.dart';
import '../common/farm_photos.dart';
import '../common/offline_banner.dart';

/// The public entry experience. Desktop uses a photographic split layout;
/// phones have a short photographic header and a single accessible form.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.signUp,
    required this.title,
    required this.subtitle,
    required this.formKey,
    required this.children,
    this.professional = false,
  });

  final bool signUp;
  final String title;
  final String subtitle;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final bool professional;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    final settings = context.watch<SettingsViewModel>();
    final colors = theme.colorScheme;
    final form = AutofillGroup(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AuthSwitch(signUp: signUp),
            const SizedBox(height: 17),
            Text(title, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(subtitle, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
            const SizedBox(height: 18),
            ...children,
            const SizedBox(height: 8),
            if (signUp && !professional)
              TextButton.icon(
                onPressed: () => _showPartnerOptions(context),
                icon: const Icon(Icons.diversity_3_outlined, size: 18),
                label: Text(text.joinTeam),
              ),
            TextButton(
              onPressed: () => openPrivacy(context),
              child: Text(text.privacyPolicy, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
            ),
          ],
        ),
      ),
    );
    final header = Row(
      children: [
        const Expanded(child: BrandHeader(markSize: 36, showTagline: false)),
        TextButton(
          key: const ValueKey('auth-language'),
          onPressed: () => settings.setLanguage(settings.locale.languageCode == 'en' ? 'ur' : 'en'),
          child: Text(settings.locale.languageCode == 'en' ? 'اردو' : 'English'),
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: LayoutBuilder(builder: (context, constraints) {
                final wide = constraints.maxWidth >= 850;
                if (wide) {
                  return Row(
                    children: [
                      Expanded(
                        flex: 11,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: _AuthPhoto(height: constraints.maxHeight - 32, large: true),
                        ),
                      ),
                      Expanded(
                        flex: 10,
                        child: Column(
                          children: [
                            Padding(padding: const EdgeInsets.fromLTRB(30, 18, 30, 8), child: header),
                            Expanded(
                              child: Center(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 430),
                                    child: form,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 510),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          header,
                          const SizedBox(height: 18),
                          form,
                          const SizedBox(height: 18),
                          const _AuthPhoto(height: 128),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthPhoto extends StatelessWidget {
  const _AuthPhoto({required this.height, this.large = false});
  final double height;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: height.clamp(120.0, 2000.0).toDouble(),
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Keep the farmer's face in view when the desktop panel crops the
            // tall source photo; retain the original compact mobile framing.
            FarmPhoto(
              FarmPhotos.onboarding,
              radius: 0,
              alignment: large
                  ? const Alignment(0.65, -0.85)
                  : const Alignment(0, -0.55),
            ),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0x180B2B1F), Color(0xED0C2E20)],
              stops: [0, .45, 1],
            ))),
            PositionedDirectional(
              start: large ? 34 : 16, end: large ? 34 : 16, bottom: large ? 38 : 15,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (large) ...[
                    Text(text.tagline, style: const TextStyle(color: Color(0xFFD2E7B6), fontWeight: FontWeight.w600, fontSize: 15)),
                    const SizedBox(height: 12),
                  ],
                  Text(text.authPhotoHeadline, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontSize: large ? 44 : 24,
                          fontWeight: FontWeight.w800, height: 1.1)),
                  const SizedBox(height: 6),
                  Text(text.authPhotoSubtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontSize: large ? 17 : 12, height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segmented control with an animated selection indicator, not two role links.
class _AuthSwitch extends StatelessWidget {
  const _AuthSwitch({required this.signUp});
  final bool signUp;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: signUp ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: .5, heightFactor: 1,
              child: DecoratedBox(decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(color: Colors.black.withAlpha(16), blurRadius: 6, offset: const Offset(0, 2))],
              )),
            ),
          ),
          Row(
            children: [
              for (final (registration, label, route) in [
                (false, text.signInTab, AppRoutes.welcome),
                (true, text.signUpTab, AppRoutes.registerFarmer),
              ])
                Expanded(
                  child: Semantics(
                    selected: signUp == registration,
                    button: true,
                    child: TextButton(
                      key: ValueKey(registration ? 'auth-signup-tab' : 'auth-signin-tab'),
                      style: TextButton.styleFrom(
                        foregroundColor: signUp == registration ? colors.primary : colors.onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      onPressed: () => context.goNamed(route),
                      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

void _showPartnerOptions(BuildContext context) {
  final text = AppLocalizations.of(context);
  final router = GoRouter.of(context);
  showModalBottomSheet<void>(
    context: context, showDragHandle: true, isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text.partnerTitle, style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(text.partnerSubtitle),
            const SizedBox(height: 16),
            for (final (icon, title, route) in [
              (Icons.support_agent_outlined, text.roleAdvisor, AppRoutes.applyAdvisor),
              (Icons.groups_outlined, text.roleFacilitator, AppRoutes.applyFacilitator),
            ])
              Card(
                child: ListTile(
                  leading: Icon(icon),
                  title: Text(title),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    router.goNamed(route);
                  },
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
