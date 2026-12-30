import 'package:flutter/material.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/theme/ui_constant.dart';

class JalaliDatePickerFieldWidget extends StatefulWidget {
  final Jalali selectedDate;
  final Jalali? firstDate;
  final Jalali? lastDate;
  final String? title;
  final String? hint;
  final bool requiredField;
  final String? optionalText;
  final bool enabled;
  final ValueChanged<Jalali>? onChanged;

  const JalaliDatePickerFieldWidget({
    super.key,
    required this.selectedDate,
    this.firstDate,
    this.lastDate,
    this.title,
    this.hint,
    this.requiredField = false,
    this.optionalText,
    this.enabled = true,
    this.onChanged,
  });

  @override
  State<JalaliDatePickerFieldWidget> createState() =>
      _JalaliDatePickerFieldWidgetState();
}

class _JalaliDatePickerFieldWidgetState
    extends State<JalaliDatePickerFieldWidget> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: JalaliDateUtils.formatJalali(widget.selectedDate),
    );
  }

  @override
  void didUpdateWidget(covariant JalaliDatePickerFieldWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (JalaliDateUtils.compareJalaliDay(
          oldWidget.selectedDate,
          widget.selectedDate,
        ) !=
        0) {
      final formatted = JalaliDateUtils.formatJalali(widget.selectedDate);
      if (_controller.text != formatted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _controller.text != formatted) {
            _controller.text = formatted;
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Jalali _clampDate(Jalali date, Jalali min, Jalali max) {
    if (JalaliDateUtils.compareJalaliDay(date, min) < 0) return min;
    if (JalaliDateUtils.compareJalaliDay(date, max) > 0) return max;
    return date;
  }

  Future<void> _openPicker() async {
    if (!widget.enabled) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final first = widget.firstDate ?? Jalali(1390, 1, 1);
    final last = widget.lastDate ?? Jalali(1425, 12, 29);
    final initial = _clampDate(widget.selectedDate, first, last);

    final picked = await showPersianDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      locale: const Locale('fa', 'IR'),
    );

    if (!mounted || picked == null) return;
    _controller.text = JalaliDateUtils.formatJalali(picked);
    widget.onChanged?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(UiConstantsOfTextField.borderRadius);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title != null) ...[
          FieldLabelWidget(
            text: widget.title!,
            requiredField: widget.requiredField,
            optionalText: widget.optionalText,
          ),
          const SizedBox(height: 4),
        ],
        TextFormField(
          controller: _controller,
          enabled: widget.enabled,
          readOnly: true,
          showCursor: false,
          onTap: _openPicker,
          style: TextStyle(
            color: widget.enabled ? ContentColor.first : ContentColor.disable,
            fontWeight: UiConstantsOfText.subtitle.weight,
            fontSize: UiConstantsOfText.subtitle.size,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: BgColor.second,
            isDense: true,
            hintText: widget.hint,
            contentPadding: const EdgeInsetsDirectional.symmetric(
              vertical: 10,
              horizontal: 12,
            ),
            suffixIcon: Icon(
              Icons.calendar_today_rounded,
              size: 18,
              color: widget.enabled ? IconColor.primary : IconColor.disable,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: BorderColor.first),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: BorderColor.inputFill, width: 1.5),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: BorderColor.disable),
            ),
            hintStyle: TextStyle(
              color: ContentColor.placeholder,
              fontWeight: UiConstantsOfText.caption.weight,
              fontSize: UiConstantsOfText.caption.size,
            ),
          ),
        ),
      ],
    );
  }
}
