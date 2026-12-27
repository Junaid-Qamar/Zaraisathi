import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/utils/advice_labels.dart';
import '../../core/utils/farm_labels.dart';
import '../../models/advice_model.dart';
import '../../repositories/content_repository.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/cards/list_state.dart';
import '../../widgets/common/confirm_delete.dart';
import '../../widgets/common/text_dialog.dart';

/// Lists one content collection; optionally lets the user add and delete.
class ContentList extends StatelessWidget {
  const ContentList({
    super.key,
    required this.collection,
    this.canEdit = false,
    this.addLabel = '',
    this.detailLabel,
    this.tag = '',
  });

  final String collection;
  final bool canEdit;
  final String addLabel;
  final String? detailLabel;

  /// Stored with new items, for example the author's name.
  final String tag;

  @override
  Widget build(BuildContext context) {
    final repository = locator<ContentRepository>();
    return ChangeNotifierProvider(
      key: ValueKey(collection),
      create: (_) => LiveList<ContentItem>(repository.watch(collection)),
      child: Consumer<LiveList<ContentItem>>(
        builder: (context, list, _) {
          final text = AppLocalizations.of(context);
          return Column(
            children: [
              if (canEdit)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton.icon(
                    icon: const Icon(Icons.add),
                    label: Text(addLabel),
                    onPressed: () async {
                      final input = await askText(context,
                          title: addLabel,
                          label: text.titleLabel,
                          secondLabel: detailLabel);
                      if (input != null && context.mounted) {
                        await report(
                          context,
                          list.run(() => repository.add(collection,
                              title: input.$1, detail: input.$2, tag: tag)),
                        );
                      }
                    },
                  ),
                ),
              Expanded(
                child: ListState(
                  isLoading: list.isLoading,
                  hasError: list.hasError,
                  isEmpty: list.items.isEmpty,
                  emptyText: text.nothingYet,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (final item in list.items)
                        Card(
                          child: ListTile(
                            title: Text(item.title),
                            subtitle: Text([
                              if (item.detail.isNotEmpty) item.detail,
                              [
                                if (item.tag.isNotEmpty) item.tag,
                                if (item.createdAt != null)
                                  formatDate(item.createdAt!),
                              ].join(' · '),
                            ].join('\n')),
                            trailing: canEdit
                                ? IconButton(
                                    icon: const Icon(Icons.delete),
                                    onPressed: () async {
                                      if (await confirmDelete(
                                              context, item.title) &&
                                          context.mounted) {
                                        await report(
                                          context,
                                          list.run(() => repository.delete(
                                              collection, item.id)),
                                        );
                                      }
                                    },
                                  )
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
