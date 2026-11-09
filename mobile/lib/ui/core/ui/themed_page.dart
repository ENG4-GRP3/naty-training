import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A page with no AppBar on [theme], asking for status bar icons that stay
/// readable on its background.
class ThemedPage extends StatelessWidget {
  const ThemedPage({required this.theme, required this.child, super.key});

  final ThemeData theme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: theme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: theme.brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: child,
      ),
    );
  }
}
