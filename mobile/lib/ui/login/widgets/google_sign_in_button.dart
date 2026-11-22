import 'package:flutter/widgets.dart';

import 'google_sign_in_button_stub.dart'
    if (dart.library.js_interop) 'google_sign_in_button_web.dart'
    as platform;

class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({this.dark = false, super.key});

  /// Google's dark button, for the dark login.
  final bool dark;

  @override
  Widget build(BuildContext context) =>
      platform.buildGoogleSignInButton(dark: dark);
}
