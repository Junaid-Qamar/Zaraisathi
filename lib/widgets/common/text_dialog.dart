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
}) =>
    showDialog<(String, String)>(
      context: context,
      builder: (_) => _TextDialog(title, label, secondLabel, obscure, firstMaxLength),
    );

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.title, this.label, this.secondLabel, this.obscure, this.firstMaxLength);

  final String title;
  final String label;
  final String? secondLabel;
  final bool obscure;
  final int firstMaxLength;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _first,
            maxLength: widget.firstMaxLength,
            minLines: widget.firstMaxLength > 120 ? 3 : 1,
            maxLines: widget.firstMaxLength > 120 ? 5 : 1,
            obscureText: widget.obscure,
            decoration: InputDecoration(labelText: widget.label),
          ),
          if (widget.secondLabel != null)
            TextField(
              controller: _second,
              maxLength: 1000,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(labelText: widget.secondLabel),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(text.cancel),
        ),
        TextButton(
          onPressed: () {
            // Passwords are used exactly as typed.
            final first = widget.obscure ? _first.text : _first.text.trim();
            if (first.isEmpty) return;
            Navigator.pop(context, (first, _second.text.trim()));
          },
          child: Text(widget.obscure ? text.delete : text.save),
        ),
      ],
    );
  }
}
