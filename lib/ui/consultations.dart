import 'package:flutter/material.dart';
import '../core/models.dart';
import '../data/backend.dart';
import 'design.dart';

class ConsultationsPage extends StatefulWidget {
  final Backend backend;
  final Profile user;
  const ConsultationsPage({
    super.key,
    required this.backend,
    required this.user,
  });
  @override
  State<ConsultationsPage> createState() => _ConsultationsPageState();
}

class _ConsultationsPageState extends State<ConsultationsPage> {
  late Stream<SnapshotData<Entry>> stream;
  @override
  void initState() {
    super.initState();
    stream = widget.backend.consultations(widget.user);
  }

  @override
  Widget build(BuildContext context) {
    final farmer = widget.user.role == Role.farmer;
    final create = FilledButton.icon(
      onPressed:
          () => showDialog<void>(
            context: context,
            builder:
                (ctx) =>
                    NewConsultation(backend: widget.backend, user: widget.user),
          ),
      icon: const Icon(Icons.add_comment_outlined),
      label: const Text('Ask an advisor'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          farmer ? 'Advisor support' : 'Farmer consultations',
          farmer
              ? 'Connect with approved agriculture advisors.'
              : 'Respond to the farmers who contact you.',
          action: farmer ? create : null,
        ),
        const SizedBox(height: 22),
        StreamBuilder<SnapshotData<Entry>>(
          stream: stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) return const LoadError();
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final state = snapshot.data!;
            final rows = [...state.items]..sort(
              (a, b) => (b.date('updatedAt') ?? DateTime(2000)).compareTo(
                a.date('updatedAt') ?? DateTime(2000),
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SyncBanner(
                  cache: state.fromCache,
                  pending: state.pending,
                  demo: widget.backend.demo,
                ),
                const SizedBox(height: 14),
                if (rows.isEmpty)
                  EmptyState(
                    icon: Icons.forum_outlined,
                    title: 'No conversations yet',
                    message:
                        farmer
                            ? 'Start a new consultation through an approved advisor.'
                            : 'Your assigned incoming conversations will appear here.',
                    action: farmer ? create : null,
                  ),
                for (final thread in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: mint,
                          child: Icon(
                            farmer ? Icons.support_agent : Icons.person_outline,
                            color: green,
                          ),
                        ),
                        title: Text(
                          thread.text('subject'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          farmer
                              ? thread.text('advisorName')
                              : thread.text('farmerName'),
                        ),
                        trailing: StatusPill(thread.text('status')),
                        onTap:
                            () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder:
                                    (context) => ThreadScreen(
                                      backend: widget.backend,
                                      user: widget.user,
                                      thread: thread,
                                    ),
                              ),
                            ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class NewConsultation extends StatefulWidget {
  final Backend backend;
  final Profile user;
  const NewConsultation({super.key, required this.backend, required this.user});
  @override
  State<NewConsultation> createState() => _NewConsultationState();
}

class _NewConsultationState extends State<NewConsultation> {
  final form = GlobalKey<FormState>();
  final subject = TextEditingController(), message = TextEditingController();
  late Stream<SnapshotData<Entry>> directory;
  String? advisorId, advisorName;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    directory = widget.backend.advisors();
  }

  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate() || advisorId == null) return;
    setState(() => busy = true);
    try {
      await widget.backend.createConsultation(
        widget.user,
        advisorId!,
        advisorName!,
        subject.text,
        message.text,
      );
      if (mounted) {
        toast(context, 'Consultation saved.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New consultation'),
    content: SizedBox(
      width: 490,
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StreamBuilder<SnapshotData<Entry>>(
                stream: directory,
                builder: (context, s) {
                  if (s.hasError) return const Text('Unable to load advisors.');
                  if (!s.hasData) return const LinearProgressIndicator();
                  final list = s.data!.items;
                  return DropdownButtonFormField<String>(
                    value:
                        list.any((e) => e.id == advisorId) ? advisorId : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Advisor',
                      helperText:
                          list.isEmpty
                              ? 'No approved advisors available.'
                              : null,
                    ),
                    items:
                        list
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.id,
                                child: Text(
                                  '${e.text('name')} · ${e.text('district')}',
                                ),
                              ),
                            )
                            .toList(),
                    onChanged:
                        list.isEmpty
                            ? null
                            : (id) => setState(() {
                              advisorId = id;
                              advisorName = list
                                  .firstWhere((e) => e.id == id)
                                  .text('name');
                            }),
                    validator: (v) => v == null ? 'Select an advisor' : null,
                  );
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: subject,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Subject'),
                validator: (v) => v!.trim().isEmpty ? 'Enter a subject' : null,
              ),
              TextFormField(
                controller: message,
                maxLength: 2000,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Describe your concern',
                ),
                validator:
                    (v) => v!.trim().isEmpty ? 'Enter your question' : null,
              ),
              if (error != null)
                Text(error!, style: TextStyle(color: Colors.red.shade800)),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: busy ? null : submit,
        child: Text(busy ? 'Saving…' : 'Send question'),
      ),
    ],
  );
}

class ThreadScreen extends StatefulWidget {
  final Backend backend;
  final Profile user;
  final Entry thread;
  const ThreadScreen({
    super.key,
    required this.backend,
    required this.user,
    required this.thread,
  });
  @override
  State<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<ThreadScreen> {
  final message = TextEditingController();
  late Stream<SnapshotData<Entry>> conversation, messages;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    conversation = widget.backend.consultations(widget.user);
    messages = widget.backend.messages(widget.thread.id);
  }

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = message.text.trim();
    if (text.isEmpty || busy) return;
    setState(() => busy = true);
    try {
      await widget.backend.sendMessage(widget.user, widget.thread.id, text);
      message.clear();
    } catch (e) {
      if (mounted) toast(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> resolve() async {
    if (!await confirm(
      context,
      'Resolve consultation?',
      'The conversation will become read-only.',
      action: 'Resolve',
    )) {
      return;
    }
    try {
      await widget.backend.resolveConsultation(widget.thread.id);
    } catch (e) {
      if (mounted) toast(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.thread.text('subject'))),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: StreamBuilder<SnapshotData<Entry>>(
            stream: conversation,
            builder: (context, s) {
              if (s.hasError) return const LoadError();
              if (!s.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final matches = s.data!.items.where(
                (e) => e.id == widget.thread.id,
              );
              if (matches.isEmpty) {
                return const EmptyState(
                  title: 'Conversation unavailable',
                  message: 'It may have been removed or your access changed.',
                );
              }
              final thread = matches.first,
                  open = thread.text('status') == 'Open';
              final other =
                  widget.user.role == Role.farmer
                      ? thread.text('advisorName')
                      : thread.text('farmerName');
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(15),
                    child: Panel(
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: mint,
                            child: Text(initial(other)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  other,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                StatusPill(thread.text('status')),
                              ],
                            ),
                          ),
                          if (open)
                            OutlinedButton(
                              onPressed: resolve,
                              child: const Text('Resolve'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<SnapshotData<Entry>>(
                      stream: messages,
                      builder: (context, m) {
                        if (m.hasError) return const LoadError();
                        if (!m.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final rows = m.data!.items;
                        if (rows.isEmpty) {
                          return const Center(child: Text('No messages yet.'));
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 7,
                          ),
                          itemCount: rows.length,
                          itemBuilder: (context, i) {
                            final row = rows[i],
                                mine = row.text('senderId') == widget.user.id;
                            final stamp = row.date('createdAt');
                            return Align(
                              alignment:
                                  mine
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 560,
                                ),
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: mine ? mint : Colors.white,
                                  border: Border.all(color: line),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      mine ? 'You' : other,
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    SelectableText(
                                      row.text('text'),
                                      style: const TextStyle(fontSize: 15),
                                    ),
                                    if (stamp != null)
                                      Text(
                                        dayString(stamp),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: muted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  if (open)
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: message,
                              maxLength: 2000,
                              minLines: 1,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText: 'Write a message…',
                                counterText: '',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: busy ? null : send,
                            tooltip: 'Send message',
                            icon: const Icon(Icons.send),
                          ),
                        ],
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.all(18),
                      child: Text(
                        'This conversation is resolved.',
                        style: TextStyle(color: muted),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
