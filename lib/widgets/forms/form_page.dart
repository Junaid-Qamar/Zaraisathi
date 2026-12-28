import 'package:flutter/material.dart';

import '../common/offline_banner.dart';

/// Shared layout: a centred, scrollable column that suits phones and desktops.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.children,
    this.formKey,
    this.maxWidth = 420,
    this.footer,
    this.alignTop = false,
  });

  final String title;
  final List<Widget> children;
  final GlobalKey<FormState>? formKey;
  final double maxWidth;
  final Widget? footer;
  final bool alignTop;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      bottomNavigationBar: footer == null ? null : SafeArea(
        child: Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: Center(heightFactor: 1, child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SizedBox(width: double.infinity, child: footer),
          ))),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: Align(
                alignment: alignTop ? Alignment.topCenter : Alignment.center,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
