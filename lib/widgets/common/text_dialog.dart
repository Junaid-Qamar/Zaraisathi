import 'package:flutter/material.dart';

import '../../core/localization/generated/app_localizations.dart';

/// Asks for one or two pieces of text. Returns null if cancelled or empty.
Future<(String, String)?> askText(
  BuildContext context, {
  required String title,
  required String label,
  String? secondLabel,
  bool obscure = false,
  int firstMaxLength = 120,
  Future<bool> Function((String, String))? onSave,
}) =>
    showDialog<(String, String)>(
      context: context,
      barrierDismissible: onSave == null,
      builder: (_) => _TextDialog(title, label, secondLabel, obscure, firstMaxLength, onSave),
    );

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.title, this.label, this.secondLabel, this.obscure, this.firstMaxLength, this.onSave);

  final String title;
  final String label;
  final String? secondLabel;
  final bool obscure;
  final int firstMaxLength;
  final Future<bool> Function((String, String))? onSave;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  bool _saving = false, _failed = false;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return PopScope(canPop: !_saving, child: AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _first, enabled: !_saving,
            maxLength: widget.firstMaxLength,
            minLines: widget.firstMaxLength > 120 ? 3 : 1,
            maxLines: widget.firstMaxLength > 120 ? 5 : 1,
            obscureText: widget.obscure,
            decoration: InputDecoration(labelText: widget.label),
          ),
          if (widget.secondLabel != null)
            TextField(
              controller: _second, enabled: !_saving,
              maxLength: 1000,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(labelText: widget.secondLabel),
            ),
          if (_saving) const LinearProgressIndicator(),
          if (_failed) Text(text.contentDraftRetry, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(text.cancel),
        ),
        TextButton(
          onPressed: _saving ? null : () async {
            // Passwords are used exactly as typed.
            final first = widget.obscure ? _first.text : _first.text.trim();
            if (first.isEmpty) return;
            final input = (first, _second.text.trim());
            if (widget.onSave != null) {
              setState(() { _saving = true; _failed = false; });
              var ok = false;
              try { ok = await widget.onSave!(input); } catch (_) { ok = false; }
              if (!mounted) return;
              setState(() { _saving = false; _failed = !ok; });
              if (!ok) return;
            }
            if (context.mounted) Navigator.pop(context, input);
          },
          child: Text(widget.obscure ? text.delete : text.save),
        ),
      ],
    ));
  }
}

