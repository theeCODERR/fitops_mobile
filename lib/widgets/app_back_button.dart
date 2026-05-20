import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Back control for AppBar / custom headers. Pops the route stack when possible.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.color,
    this.fallbackLocation = '/',
    this.onPressed,
  });

  final Color? color;
  final String fallbackLocation;
  final VoidCallback? onPressed;

  static bool canNavigateBack(BuildContext context) {
    return GoRouter.of(context).canPop();
  }

  static void goBack(BuildContext context, {String fallbackLocation = '/'}) {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(fallbackLocation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    if (!router.canPop() && onPressed == null) {
      return const SizedBox(width: 8);
    }

    return IconButton(
      onPressed: onPressed ??
          () {
            if (router.canPop()) {
              router.pop();
            } else {
              router.go(fallbackLocation);
            }
          },
      icon: Icon(Icons.arrow_back_rounded, color: color),
      tooltip: 'Back',
    );
  }
}
