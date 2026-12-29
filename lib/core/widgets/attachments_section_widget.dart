import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/features/installments/domain/entities/plan_attachment_entity.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class AttachmentsSectionWidget extends StatelessWidget {
  final List<PlanAttachmentEntity> attachments;
  final ImageStorageService imageStorageService;
  final Future<void> Function(
    PlanAttachmentKind kind,
    String? title,
    String localSourcePath,
  ) onAddAttachment;
  final Future<void> Function(int attachmentId) onDeleteAttachment;
  final bool isSubmitting;

  const AttachmentsSectionWidget({
    super.key,
    required this.attachments,
    required this.imageStorageService,
    required this.onAddAttachment,
    required this.onDeleteAttachment,
    this.isSubmitting = false,
  });

  Future<void> _openAddSheet(BuildContext context) async {
    final result = await UiBottomSheet(
      context,
      title: AppStrings.addAttachmentAction,
      description: 'تصویر قرارداد، فاکتور، ضمانت‌نامه یا چک را پیوست کنید.',
      showClose: true,
      content: const _AddAttachmentSheetContent(),
    ).show<_AddAttachmentPayload>();

    if (result == null) return;
    await onAddAttachment(
      result.kind,
      result.title,
      result.localSourcePath,
    );
  }

  Future<void> _openZoomViewer(
    BuildContext context,
    PlanAttachmentEntity item,
    File file,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: BgColor.second,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiText.t4(
                          text: item.displayTitle,
                          color: ContentColor.first,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                        UiText.tiny(
                          text:
                              '${item.kind.label} • ${JalaliDateUtils.formatEpoch(item.createdAt)}',
                          color: ContentColor.second,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: Icon(Icons.close_rounded, color: IconColor.first),
                  ),
                ],
              ),
            ),
            Flexible(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      file,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 48,
                          color: IconColor.second,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.all(12),
              child: UiOutlinedButton(
                size: UiSize.small,
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: UiText.caption(
                  text: AppStrings.close,
                  color: ContentColor.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    PlanAttachmentEntity item,
  ) async {
    final id = item.id;
    if (id == null) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.deleteAttachmentTitle,
          color: ContentColor.first,
        ),
        content: UiText.subtitle(
          text: AppStrings.deleteAttachmentConfirm,
          color: ContentColor.second,
        ),
        actionsPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: UiOutlinedButton(
                  size: UiSize.medium,
                  fitContent: true,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: UiText.t4(
                    text: AppStrings.cancel,
                    color: ContentColor.primary,
                    maxLines: 1,
                  ),
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiFilledButton(
                  size: UiSize.medium,
                  fitContent: true,
                  backgroundColor: BgColor.danger,
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    await onDeleteAttachment(id);
                  },
                  child: UiText.t4(
                    text: AppStrings.delete,
                    color: ContentColor.onPrimary,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return UiCard.medium(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.folder_copy_outlined, size: 18, color: IconColor.primary),
              const SizedBox(width: 6),
              Expanded(
                child: UiText.t4(
                  text: AppStrings.attachmentsTitle,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              UiOutlinedButton.icon(
                size: UiSize.small,
                fitContent: true,
                onPressed: isSubmitting ? null : () => _openAddSheet(context),
                icon: const Icon(Icons.add_a_photo_outlined, size: 15),
                label: UiText.caption(
                  text: AppStrings.addAttachmentAction,
                  color: ContentColor.primary,
                  maxLines: 1,
                ),
              ),
            ],
          ),
          if (attachments.isEmpty) ...[
            const UiSpace.vertical(space: Space.s8),
            Container(
              padding: const EdgeInsetsDirectional.all(10),
              decoration: BoxDecoration(
                color: BgColor.third,
                borderRadius: BorderRadius.circular(10),
              ),
              child: UiText.caption(
                text:
                    'قرارداد، فاکتور خرید، ضمانت‌نامه یا تصویر چک‌های مرتبط را می‌توانید این‌جا بایگانی کنید.',
                color: ContentColor.second,
              ),
            ),
          ] else ...[
            const UiSpace.vertical(space: Space.s10),
            for (var i = 0; i < attachments.length; i++) ...[
              if (i > 0) const UiSpace.vertical(space: Space.s8),
              _AttachmentTileWidget(
                item: attachments[i],
                imageStorageService: imageStorageService,
                onTap: (file) => _openZoomViewer(context, attachments[i], file),
                onDelete: () => _confirmDelete(context, attachments[i]),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _AttachmentTileWidget extends StatelessWidget {
  final PlanAttachmentEntity item;
  final ImageStorageService imageStorageService;
  final ValueChanged<File> onTap;
  final VoidCallback onDelete;

  const _AttachmentTileWidget({
    required this.item,
    required this.imageStorageService,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<File?>(
      future: imageStorageService.resolveReceiptFile(item.filePath),
      builder: (context, snapshot) {
        final file = snapshot.data;
        return InkWell(
          onTap: file != null ? () => onTap(file) : null,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsetsDirectional.all(8),
            decoration: BoxDecoration(
              color: BgColor.third,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: BorderColor.first),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 48,
                    height: 48,
                    color: BgColor.second,
                    child: file != null
                        ? Image.file(
                            file,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.image_not_supported_outlined,
                              size: 20,
                              color: IconColor.second,
                            ),
                          )
                        : Icon(
                            Icons.description_outlined,
                            size: 22,
                            color: IconColor.primary,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiText.t5(
                        text: item.displayTitle,
                        color: ContentColor.first,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      UiText.tiny(
                        text:
                            '${item.kind.label} • ${JalaliDateUtils.formatEpoch(item.createdAt)}',
                        color: ContentColor.second,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: AppStrings.delete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: IconColor.danger,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AddAttachmentPayload {
  final PlanAttachmentKind kind;
  final String? title;
  final String localSourcePath;

  const _AddAttachmentPayload({
    required this.kind,
    this.title,
    required this.localSourcePath,
  });
}

class _AddAttachmentSheetContent extends StatefulWidget {
  const _AddAttachmentSheetContent();

  @override
  State<_AddAttachmentSheetContent> createState() =>
      _AddAttachmentSheetContentState();
}

class _AddAttachmentSheetContentState extends State<_AddAttachmentSheetContent> {
  final TextEditingController _titleController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  PlanAttachmentKind _kind = PlanAttachmentKind.contract;
  String? _selectedPath;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(source: source);
    if (file == null || !mounted) return;
    setState(() => _selectedPath = file.path);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabelWidget(text: AppStrings.attachmentKindLabel),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: PlanAttachmentKind.values.map((k) {
            final selected = k == _kind;
            return ChoiceChip(
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              label: UiText.caption(
                text: k.label,
                color: selected ? ContentColor.onPrimary : ContentColor.first,
              ),
              selected: selected,
              selectedColor: BgColor.primary,
              backgroundColor: BgColor.third,
              side: BorderSide(
                color: selected ? BorderColor.primary : BorderColor.first,
              ),
              onSelected: (_) => setState(() => _kind = k),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        const FieldLabelWidget(
          text: AppStrings.attachmentTitleLabel,
          optionalText: AppStrings.optional,
        ),
        UiTextField(
          controller: _titleController,
          hint: 'مثلاً: صفحه اول قرارداد یا تصویر برگه چک',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            UiOutlinedButton.icon(
              size: UiSize.small,
              fitContent: true,
              onPressed: () => _pickImage(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined, size: 17),
              label: UiText.caption(
                text: AppStrings.receiptFromGallery,
                color: ContentColor.primary,
                maxLines: 1,
              ),
            ),
            UiOutlinedButton.icon(
              size: UiSize.small,
              fitContent: true,
              onPressed: () => _pickImage(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined, size: 17),
              label: UiText.caption(
                text: AppStrings.receiptFromCamera,
                color: ContentColor.primary,
                maxLines: 1,
              ),
            ),
          ],
        ),
        if (_selectedPath != null) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(
              File(_selectedPath!),
              height: 140,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ],
        const SizedBox(height: 16),
        UiFilledButton(
          expanded: true,
          onPressed: _selectedPath == null
              ? null
              : () {
                  final title = _titleController.text.trim();
                  Navigator.of(context, rootNavigator: true).pop(
                    _AddAttachmentPayload(
                      kind: _kind,
                      title: title.isEmpty ? null : title,
                      localSourcePath: _selectedPath!,
                    ),
                  );
                },
          child: UiText.t4(
            text: AppStrings.save,
            color: ContentColor.onPrimary,
          ),
        ),
      ],
    );
  }
}
