import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class EmptyStateWidget extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateWidget({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.hasBoundedHeight ? constraints.maxHeight : 0,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: Lottie.asset('assets/lottie/empty.json'),
                    ),
                    const UiSpace.vertical(space: Space.s12),
                    UiText.subtitle(
                      text: message,
                      textAlign: TextAlign.center,
                      color: ContentColor.second,
                    ),
                    if (actionLabel != null && onAction != null) ...[
                      const UiSpace.vertical(space: Space.s16),
                      UiFilledButton(
                        fitContent: true,
                        onPressed: onAction,
                        child: UiText.t4(
                          text: actionLabel!,
                          color: ContentColor.onPrimary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
