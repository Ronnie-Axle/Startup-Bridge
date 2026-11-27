import 'package:flutter/material.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';

/// Centres and constrains page content on wide viewports.
/// Every screen body should use this as its outermost wrapper.
class PageWrapper extends StatelessWidget {
  final Widget child;
  /// When true the wrapper adds standard horizontal + vertical padding.
  final bool pad;

  const PageWrapper({super.key, required this.child, this.pad = false});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final hPad = pad ? AppTokens.pagePad(w) : 0.0;
    final Widget inner = pad
        ? Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: child,
          )
        : child;

    if (w >= AppTokens.desktopBreak) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
              maxWidth: AppTokens.contentMaxWidth),
          child: inner,
        ),
      );
    }
    return inner;
  }
}
