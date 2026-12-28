import 'package:flutter/material.dart';
import 'farm_photos.dart';

/// A flexible, photographic heading that grows with translations/text size.
class WorkspaceHero extends StatelessWidget {
  const WorkspaceHero({super.key, required this.asset, required this.title,
    required this.subtitle, this.action, this.tint = const Color(0xFF123E31)});
  final String asset, title, subtitle;
  final Widget? action;
  final Color tint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final wide = box.maxWidth >= 490;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ColoredBox(color: tint, child: Stack(children: [
        if (wide) PositionedDirectional(end: 0, top: 0, bottom: 0,
          width: box.maxWidth * .48, child: FarmPhoto(asset, radius: 0))
        else Positioned.fill(child: FarmPhoto(asset, radius: 0)),
        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd, stops: wide ? const [.0, .51, .92] : const [.0, .45, 1],
            colors: [tint, tint.withValues(alpha: .94), tint.withValues(alpha: wide ? .08 : .75)])))),
        Align(alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(constraints: BoxConstraints(maxWidth: wide ? box.maxWidth * .60 : box.maxWidth),
            child: Padding(padding: EdgeInsets.symmetric(horizontal: wide ? 27 : 18, vertical: wide ? 24 : 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: -.5)),
                const SizedBox(height: 6),
                Text(subtitle, style: const TextStyle(color: Color(0xFFE4F2DF), height: 1.4)),
                if (action != null) ...[
                  const SizedBox(height: 14),
                  Align(alignment: AlignmentDirectional.centerStart, child: action),
                ],
              ])))),
      ])),
    );
  });

}

/// Variable-height cards instead of fixed grids that clip translated content.
class WorkspaceGrid extends StatelessWidget {
  const WorkspaceGrid({super.key, required this.children, this.minWidth = 320,
    this.maxColumns = 3});
  final List<Widget> children;
  final double minWidth;
  final int maxColumns;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final cols = ((box.maxWidth + 12) / (minWidth + 12)).floor().clamp(1, maxColumns).toInt();
    final width = (box.maxWidth - (cols - 1) * 12) / cols;
    return Wrap(spacing: 12, runSpacing: 12, children: [
      for (final child in children) SizedBox(width: width, child: child),
    ]);
  });
}

class WorkspaceEmpty extends StatelessWidget {
  const WorkspaceEmpty({super.key, required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Card(margin: EdgeInsets.zero, child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(children: [
      Icon(icon, size: 34, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 10),
      Text(text, textAlign: TextAlign.center),
      if (action != null) ...[const SizedBox(height: 12), action!],
    ]),
  ));
}

class WorkspaceStat extends StatelessWidget {
  const WorkspaceStat({super.key, required this.icon, required this.label, required this.value,
    this.tint = const Color(0xFF14664E)});
  final IconData icon;
  final String label, value;
  final Color tint;
  @override
  Widget build(BuildContext context) => Card(margin: EdgeInsets.zero, child: Padding(
    padding: const EdgeInsets.all(15),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(
        color: tint.withValues(alpha: .13), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.primary : tint)),
      const SizedBox(height: 9),
      Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ]),
  ));
}

/// A reusable responsive content/support layout. Both panels retain their
/// intrinsic height; no desktop-sized empty gutters on phones.
class WorkspaceSplit extends StatelessWidget {
  const WorkspaceSplit({super.key, required this.main, required this.support,
    this.breakpoint = 820, this.mainFlex = 3, this.supportFlex = 2});
  final Widget main, support;
  final double breakpoint;
  final int mainFlex, supportFlex;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    if (box.maxWidth < breakpoint) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        main, const SizedBox(height: 16), support,
      ]);
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: mainFlex, child: main),
      const SizedBox(width: 16),
      Expanded(flex: supportFlex, child: support),
    ]);
  });
}

/// Shared settings and analytics panel with accessible section headings.
class WorkspaceSection extends StatelessWidget {
  const WorkspaceSection({super.key, required this.icon, required this.title,
    required this.child, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Card(margin: EdgeInsets.zero, child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(
            color: c.primaryContainer, borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, size: 21, color: c.onPrimaryContainer)),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: theme.textTheme.titleLarge),
            if (subtitle != null) Text(subtitle!, style: theme.textTheme.bodySmall),
          ])),
        ]),
        const SizedBox(height: 18),
        child,
      ]),
    ));
  }
}
