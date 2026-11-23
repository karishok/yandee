import 'package:flutter/widgets.dart';

/// Keeps a screen's text column readable on a wide screen: [child] is never
/// wider than [maxWidth] and sits in the middle. On a phone, narrower than
/// that, it changes nothing.
class MaxWidthBody extends StatelessWidget {
  const MaxWidthBody({super.key, required this.child});

  static const double maxWidth = 560;

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
