import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/advice_labels.dart';
import '../../models/advice_model.dart';
import '../../repositories/content_repository.dart';
import '../../repositories/user_repository.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/forms/form_page.dart';
import '../../widgets/forms/profile_fields.dart';

/// Register a farmer who has no account, with their permission.
class RegisterManagedView extends StatefulWidget {
  const RegisterManagedView({super.key});

  @override
  State<RegisterManagedView> createState() => _RegisterManagedViewState();
}

class _RegisterManagedViewState extends State<RegisterManagedView> {
  final _formKey = GlobalKey<FormState>();
  final _profile = ProfileControllers();
  bool _consent = false;

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return ChangeNotifierProvider(
      create: (_) => LiveList<ContentItem>(
          locator<ContentRepository>().watch('villages')),
      child: Consumer<LiveList<ContentItem>>(
        builder: (context, villages, _) => FormPage(
          title: text.registerFarmer,
          formKey: _formKey,
          maxWidth: 580,
          alignTop: true,
          children: [
            Text(text.registerFarmer, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(text.adminProfileDetails, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 18),
            if (villages.items.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: InputDecoration(labelText: text.village),
                items: [
                  for (final v in villages.items)
                    DropdownMenuItem(value: v.id, child: Text(v.title, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (id) {
                  for (final v in villages.items) {
                    if (v.id != id) continue;
                    _profile.village.text = v.title;
                    _profile.district.text = v.detail;
                  }
                },
              ),
              const SizedBox(height: 12),
            ],
            ProfileFields(controllers: _profile),
            CheckboxListTile(
              value: _consent,
              onChanged: (v) => setState(() => _consent = v ?? false),
              title: Text(text.consent),
            ),
            if (villages.isSaving) const LinearProgressIndicator(),
            FilledButton(
              onPressed: !_consent || villages.isSaving
                  ? null
                  : () async {
                      if (!_formKey.currentState!.validate()) return;
                      final router = GoRouter.of(context);
                      final ok = await reportLiveWrite(context, villages,
                        () => locator<UserRepository>().registerManagedFarmer(_profile.details),
                        success: text.saved);
                      if (ok && context.mounted) {
                        router.goNamed(AppRoutes.homeName('facilitator'));
                      }
                    },
              child: Text(text.save),
            ),
          ],
        ),
      ),
    );
  }
}
