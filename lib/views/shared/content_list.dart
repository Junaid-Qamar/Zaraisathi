import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
class ContentList extends StatefulWidget {
  const ContentList({
    super.key,
    required this.collection,
    this.canEdit = false,
    this.addLabel = '',
    this.detailLabel,
    this.tag = '',
    this.managementStyle = false,
    this.repository,
    this.editorUid,
  });

  final String collection;
  final bool canEdit;
  final String addLabel;
  final String? detailLabel;

  /// Stored with new items, for example the author's name.
  final String tag;
  final bool managementStyle;
  final ContentRepository? repository;
  /// When set, only the author can delete their own announcement.
  final String? editorUid;

  @override
  State<ContentList> createState() => _ContentListState();
}

class _ContentListState extends State<ContentList> {
  String _query = '';

  @override
  void didUpdateWidget(covariant ContentList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collection != widget.collection) _query = '';
  }

  @override
  Widget build(BuildContext context) {
    final collection = widget.collection;
    final canEdit = widget.canEdit;
    final addLabel = widget.addLabel;
    final detailLabel = widget.detailLabel;
    final tag = widget.tag;
    final managementStyle = widget.managementStyle;
    final repository = widget.repository;
    final editorUid = widget.editorUid;
    final store = repository ?? locator<ContentRepository>();
    return ChangeNotifierProvider(
      key: ValueKey(collection),
      create: (_) => LiveList<ContentItem>(store.watch(collection)),
      child: Consumer<LiveList<ContentItem>>(
        builder: (context, list, _) {
          final text = AppLocalizations.of(context);
          final theme = Theme.of(context);
          final locale = Localizations.localeOf(context).toLanguageTag();
          final icon = switch (collection) {
            'announcements' => Icons.campaign_outlined,
            'villages' => Icons.location_on_outlined,
            'guidance_categories' => Icons.category_outlined,
            _ => Icons.history,
          };
          Future<void> add() async {
            await askText(context, title: addLabel,
              label: text.titleLabel, secondLabel: detailLabel,
              onSave: (input) => reportLiveWrite(context, list, () => store.add(collection,
                title: input.$1, detail: input.$2, tag: tag), success: text.saved));
          }
          Future<void> remove(ContentItem item) async {
            if (await confirmDelete(context, item.title) && context.mounted) {
              await reportLiveWrite(context, list, () => store.delete(collection, item.id), success: text.saved);
            }
          }
          final addButton = FilledButton.icon(icon: const Icon(Icons.add),
            label: Text(addLabel), onPressed: list.isSaving ? null : add);
          final filtered = list.items.where((item) =>
            '${item.title} ${item.detail} ${item.tag}'.toLowerCase().contains(_query.trim().toLowerCase())).toList();
          final numbers = NumberFormat.decimalPattern(locale);
          final countLabel = '${text.adminItems}: ${numbers.format(filtered.length)} / ${numbers.format(list.items.length)}';
          return Column(
            children: [
              if (managementStyle)
                Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 6), child: Row(children: [
                  Expanded(child: Text(list.hasError || list.isLoading ? '' : countLabel,
                    style: theme.textTheme.titleMedium)),
                  if (canEdit) addButton,
                ]))
              else if (canEdit)
                Padding(padding: const EdgeInsets.all(12), child: addButton),
              if (managementStyle)
                Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 6), child: TextField(
                  key: ValueKey('content-search-$collection'),
                  decoration: InputDecoration(labelText: text.staffSearchContent, prefixIcon: const Icon(Icons.search)),
                  onChanged: (value) => setState(() => _query = value),
                )),
              if (list.isSaving) const LinearProgressIndicator(),
              Expanded(
                child: ListState(
                  isLoading: list.isLoading,
                  hasError: list.hasError,
                  isEmpty: filtered.isEmpty,
                  emptyText: list.items.isEmpty ? text.nothingYet : text.noFilterResults,
                  child: ListView.builder(
                    padding: EdgeInsets.all(managementStyle ? 20 : 12),
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final item = filtered[i];
                      final metadata = [
                        if (item.tag.isNotEmpty) item.tag,
                        if (item.createdAt != null) managementStyle
                          ? DateFormat.yMMMd(locale).add_jm().format(item.createdAt!.toLocal())
                          : formatDate(item.createdAt!),
                      ].join(' · ');
                      final deleteButton = canEdit && (editorUid == null || item.createdBy == editorUid) ? IconButton(
                        tooltip: text.delete, icon: Icon(managementStyle ? Icons.delete_outline : Icons.delete),
                        onPressed: list.isSaving ? null : () => remove(item),
                      ) : null;
                      if (!managementStyle) return Card(child: ListTile(
                        title: Text(item.title), subtitle: Text([
                          if (item.detail.isNotEmpty) item.detail, metadata,
                        ].join('\n')), trailing: deleteButton,
                      ));
                      return Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(
                        padding: const EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(width: 42, height: 42, decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
                            child: Icon(icon, color: theme.colorScheme.onPrimaryContainer)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(item.title, style: theme.textTheme.titleMedium),
                            if (item.detail.isNotEmpty) ...[
                              const SizedBox(height: 6), Text(item.detail, maxLines: 3, overflow: TextOverflow.ellipsis),
                              TextButton(onPressed: () => showDialog<void>(context: context, builder: (dialog) => AlertDialog(
                                title: Text(item.title), scrollable: true, content: SelectableText(item.detail),
                                actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: Text(text.cancel))],
                              )), child: Text(text.details)),
                            ],
                            if (metadata.isNotEmpty) ...[const SizedBox(height: 8), Text(metadata,
                              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))],
                          ])),
                          if (deleteButton != null) deleteButton,
                        ]),
                      ));
                    },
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
