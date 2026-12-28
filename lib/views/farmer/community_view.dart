import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/di/service_locator.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../models/community_model.dart';
import '../../models/user_model.dart';
import '../../repositories/community_repository.dart';
import '../../services/ai/ai_photo.dart';
import '../../viewmodels/acting_farmer.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/connectivity_viewmodel.dart';
import '../../viewmodels/live_list.dart';
import '../../widgets/common/confirm_delete.dart';
import '../../widgets/common/farm_photos.dart';
import '../../widgets/common/workspace_panels.dart';
import '../../widgets/navigation/farmer_scaffold.dart';

class CommunityView extends StatelessWidget {
  const CommunityView({super.key});
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final profile = context.watch<AuthViewModel>().profile;
    final acting = context.watch<ActingFarmer>().farmer;
    if (profile == null || profile.status != AccountStatus.active ||
        profile.role != UserRole.farmer || acting != null) {
      return Scaffold(appBar: AppBar(title: Text(t.communityTitle)),
        body: Center(child: Text(t.writePermissionDenied)));
    }
    final repo = locator<CommunityRepository>();
    return ChangeNotifierProvider(key: ValueKey(profile.uid),
      create: (_) => LiveList<CommunityPost>(repo.watchPosts()),
      child: FarmerScaffold(title: t.communityTitle, selected: null,
        body: CommunityPanel(profile: profile, repository: repo)));
  }
}

/// The feed and compose flow are also injectable for widget tests.
class CommunityPanel extends StatelessWidget {
  const CommunityPanel({super.key, required this.profile, required this.repository});
  final UserModel profile;
  final CommunityRepository repository;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final list = context.watch<LiveList<CommunityPost>>();
    final online = context.watch<ConnectivityViewModel>().isOnline;
    void compose() => showModalBottomSheet<void>(
      context: context, isScrollControlled: true, showDragHandle: true,
      builder: (_) => _ComposeSheet(profile: profile, repository: repository));
    return LayoutBuilder(builder: (context, box) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 820),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (box.maxWidth >= 760) ...[
              WorkspaceHero(asset: FarmPhotos.landscape, title: t.communityTitle,
                subtitle: t.communityPrompt),
              const SizedBox(height: 12),
            ],
            Row(children: [
              Expanded(child: Text(t.communityRecent, style: theme.textTheme.headlineSmall)),
              FilledButton.icon(key: const ValueKey('community-create'), onPressed: online ? compose : null,
                icon: const Icon(Icons.add), label: Text(t.communityCreate)),
            ]),
            const SizedBox(height: 10),
            if (!online) Text(t.writeConnectionRequired, style: TextStyle(color: theme.colorScheme.error)),
            if (list.isLoading) const Center(child: CircularProgressIndicator())
            else if (list.hasError) WorkspaceEmpty(icon: Icons.cloud_off_outlined, text: t.errorUnknown)
            else if (list.items.isEmpty) WorkspaceEmpty(icon: Icons.forum_outlined, text: t.communityEmpty)
            else for (final post in list.items)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: _PostCard(
                key: ValueKey(post.id), post: post, profile: profile, repository: repository, online: online)),
          ]))),
      ]));
  }
}

class _ComposeSheet extends StatefulWidget {
  const _ComposeSheet({required this.profile, required this.repository});
  final UserModel profile;
  final CommunityRepository repository;
  @override
  State<_ComposeSheet> createState() => _ComposeSheetState();
}
class _ComposeSheetState extends State<_ComposeSheet> {
  final _draft = TextEditingController();
  AiPhoto? _photo;
  bool _busy = false, _error = false, _photoError = false;
  @override
  void dispose() { _draft.dispose(); super.dispose(); }
  Future<void> _choose() async {
    try {
      final photo = await pickAiPhoto(ImageSource.gallery);
      if (!mounted || photo == null) return;
      setState(() {
        _photoError = photo.bytes.length > FirestoreCommunityRepository.maxPhotoBytes;
        if (!_photoError) _photo = photo;
      });
    } catch (_) {
      if (mounted) setState(() => _photoError = true);
    }
  }
  Future<void> _publish() async {
    if (_busy || _draft.text.trim().isEmpty) return;
    setState(() { _busy = true; _error = false; });
    try {
      await widget.repository.publish(widget.profile, _draft.text, photo: _photo);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() { _busy = false; _error = true; });
    }
  }
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SafeArea(child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(t.communityCreate, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          TextField(key: const ValueKey('community-post-draft'), controller: _draft,
            enabled: !_busy, minLines: 3, maxLines: 6, maxLength: 2000,
            decoration: InputDecoration(hintText: t.communityPrompt),
            onChanged: (_) => setState(() {})),
          if (_photo != null) ...[
            ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(_photo!.bytes, height: 160, fit: BoxFit.cover)),
            TextButton.icon(onPressed: _busy ? null : () => setState(() => _photo = null),
              icon: const Icon(Icons.close), label: Text(t.removePhoto)),
          ],
          OutlinedButton.icon(onPressed: _busy ? null : _choose,
            icon: const Icon(Icons.add_photo_alternate_outlined), label: Text(t.gallery)),
          const SizedBox(height: 8),
          Text(t.communityPhotoPolicy, style: Theme.of(context).textTheme.bodySmall),
          if (_photoError) Text(t.communityPhotoError, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (_error) Text(t.errorUnknown, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          const SizedBox(height: 12),
          if (_busy) const LinearProgressIndicator(),
          FilledButton(key: const ValueKey('community-publish'), onPressed: _busy || _draft.text.trim().isEmpty ? null : _publish,
            child: Text(t.publish)),
        ]))));
  }
}

class _PostCard extends StatefulWidget {
  const _PostCard({super.key, required this.post, required this.profile,
    required this.repository, required this.online});
  final CommunityPost post;
  final UserModel profile;
  final CommunityRepository repository;
  final bool online;
  @override
  State<_PostCard> createState() => _PostCardState();
}
class _PostCardState extends State<_PostCard> {
  late final _reactions = widget.repository.watchReactions(widget.post.id);
  late final Future<Uint8List?>? _image = widget.post.photoPath.isEmpty
    ? null : widget.repository.loadPhoto(widget.post.photoPath);
  bool _busy = false;
  Future<void> _write(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try { await action(); }
    catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).errorUnknown)));
    } finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final post = widget.post;
    final name = post.authorName.trim();
    return Card(margin: EdgeInsets.zero, clipBehavior: Clip.antiAlias, child: Padding(
      padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          CircleAvatar(backgroundColor: theme.colorScheme.primaryContainer,
            foregroundColor: theme.colorScheme.onPrimaryContainer,
            child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase())),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(post.authorName, style: theme.textTheme.titleMedium),
            if (post.createdAt != null) Text(DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
              .add_jm().format(post.createdAt!.toLocal()), style: theme.textTheme.bodySmall),
          ])),
          if (post.authorId == widget.profile.uid) IconButton(tooltip: t.delete, onPressed: !widget.online || _busy ? null : () async {
            if (await confirmDelete(context, t.communityDeletePost) && mounted) {
              await _write(() => widget.repository.deletePost(post));
            }
          }, icon: const Icon(Icons.more_horiz)),
        ]),
        const SizedBox(height: 10),
        SelectableText(post.text, style: theme.textTheme.bodyMedium),
        if (_image != null) ...[
          const SizedBox(height: 12),
          FutureBuilder<Uint8List?>(future: _image, builder: (context, snap) {
            if (snap.hasError) return Text(t.errorUnknown, style: theme.textTheme.bodySmall);
            if (snap.connectionState != ConnectionState.done) return const LinearProgressIndicator();
            if (snap.data == null) return Text(t.errorUnknown, style: theme.textTheme.bodySmall);
            return ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(snap.data!,
              height: 220, fit: BoxFit.cover, errorBuilder: (_, _, _) => Text(t.errorUnknown)));
          }),
        ],
        const Divider(height: 24),
        Wrap(spacing: 10, runSpacing: 4, children: [
          StreamBuilder<Set<String>>(stream: _reactions, builder: (context, snap) {
            final liked = snap.data?.contains(widget.profile.uid) ?? false;
            return TextButton.icon(key: ValueKey('community-like-${post.id}'),
              onPressed: !widget.online || _busy || !snap.hasData || snap.hasError ? null : () =>
                _write(() => widget.repository.react(post.id, widget.profile.uid, !liked)),
              icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? theme.colorScheme.error : null),
              label: Text('${liked ? t.communityUnlike : t.communityLike}${snap.hasData && !snap.hasError ? ' · ${snap.data!.length}' : ''}'));
          }),
          TextButton.icon(onPressed: () => showModalBottomSheet<void>(
            context: context, isScrollControlled: true, showDragHandle: true,
            builder: (_) => _CommentsSheet(profile: widget.profile, repository: widget.repository,
              post: post, online: widget.online)),
            icon: const Icon(Icons.chat_bubble_outline), label: Text(t.communityComments)),
        ]),
      ]),
    ));
  }
}

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({required this.profile, required this.repository, required this.post, required this.online});
  final UserModel profile;
  final CommunityRepository repository;
  final CommunityPost post;
  final bool online;
  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}
class _CommentsSheetState extends State<_CommentsSheet> {
  final _draft = TextEditingController();
  late final _comments = widget.repository.watchComments(widget.post.id);
  bool _busy = false, _error = false;
  @override
  void dispose() { _draft.dispose(); super.dispose(); }
  Future<void> _send() async {
    if (_busy || _draft.text.trim().isEmpty) return;
    setState(() { _busy = true; _error = false; });
    try {
      await widget.repository.comment(widget.post.id, widget.profile, _draft.text);
      if (mounted) _draft.clear();
    } catch (_) { if (mounted) setState(() => _error = true); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SafeArea(child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(height: MediaQuery.sizeOf(context).height * .56, child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Column(children: [
          Text(t.communityComments, style: Theme.of(context).textTheme.titleLarge),
          Expanded(child: StreamBuilder<List<CommunityComment>>(stream: _comments, builder: (context, snap) {
            if (snap.hasError) return Center(child: Text(t.errorUnknown));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            if (snap.data!.isEmpty) return Center(child: Text(t.nothingYet));
            return ListView(children: [for (final comment in snap.data!) ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(comment.authorName), subtitle: Text(comment.text))]);
          })),
          if (_error) Text(t.errorUnknown, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          Row(children: [
            Expanded(child: TextField(key: const ValueKey('community-comment-draft'), controller: _draft,
              enabled: widget.online && !_busy, maxLength: 1000, maxLines: 3, minLines: 1,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: t.communityCommentHint, counterText: ''))),
            const SizedBox(width: 8),
            IconButton.filled(key: const ValueKey('community-send-comment'),
              onPressed: widget.online && !_busy && _draft.text.trim().isNotEmpty ? _send : null,
              tooltip: t.chatSend, icon: const Icon(Icons.send)),
          ]),
        ]),
      ))));
  }
}
