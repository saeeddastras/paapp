import 'package:flutter/material.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class FieldLabelWidget extends StatelessWidget {
  final String text;
  final bool requiredField;
  final String? optionalText;

  const FieldLabelWidget({
    super.key,
    required this.text,
    this.requiredField = false,
    this.optionalText,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        UiText.t4(text: text, color: ContentColor.first),
        if (requiredField) UiText.t4(text: '*', color: ContentColor.danger),
        if (optionalText != null)
          UiText.caption(text: optionalText!, color: ContentColor.third),
      ],
    );
  }
}
