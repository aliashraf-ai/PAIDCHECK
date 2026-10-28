import 'package:flutter/widgets.dart';

import '../../bridge/host_port.dart';

/// Keeps the window `FLAG_SECURE` while it is on screen: no screenshots,
/// no Recents thumbnail, no casting (PRD §10.2 items 5 and 9). Several
/// scopes can overlap; the flag is cleared when the last one goes.
class SecureScope extends StatefulWidget {
  final Widget child;
  final ScreenSecurity security;

  const SecureScope({super.key, required this.child, this.security = const ChannelHost()});

  @override
  State<SecureScope> createState() => _SecureScopeState();
}

class _SecureScopeState extends State<SecureScope> {
  static int _active = 0;
  late final ScreenSecurity _security = widget.security;

  @override
  void initState() {
    super.initState();
    _active++;
    _security.setSecure(true);
  }

  @override
  void dispose() {
    if (--_active == 0) _security.setSecure(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
