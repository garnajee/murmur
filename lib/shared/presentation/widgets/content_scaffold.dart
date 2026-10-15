import 'package:flutter/material.dart';

class ContentScaffold extends StatelessWidget {
  const ContentScaffold({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 28),
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: padding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
