import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';

const double kAppFormFieldGap = 16;

/// Vertical spacing between stacked form fields.
class AppFormGap extends StatelessWidget {
  const AppFormGap({super.key, this.height = kAppFormFieldGap});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(height: height);
}

/// Shared decoration so every field (text, date, time, dropdown) looks identical.
InputDecoration appFieldDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  Widget? suffixIcon,
  int? maxLines,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: AppColors.surfaceAlt,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    alignLabelWithHint: maxLines != null && maxLines > 1,
    floatingLabelStyle: const TextStyle(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w600,
      fontSize: 12,
    ),
    labelStyle: const TextStyle(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w600,
      fontSize: 12,
    ),
    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 15),
    contentPadding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border, width: 1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.error),
    ),
  );
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.obscureText = false,
    this.onChanged,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool obscureText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      obscureText: obscureText,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
      decoration: appFieldDecoration(
        context,
        label: label,
        hint: hint,
        maxLines: maxLines,
      ),
    );
  }
}

/// Toggle row styled like other form fields.
class AppSwitchField extends StatelessWidget {
  const AppSwitchField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: appFieldDecoration(context, label: label),
      child: Row(
        children: [
          Expanded(
            child: subtitle != null
                ? Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.textMuted))
                : const SizedBox.shrink(),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primary.withValues(alpha: 0.45),
            activeThumbColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class AppDateField extends StatelessWidget {
  const AppDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint = 'Tap to select date',
  });

  final String label;
  final String? value;
  final ValueChanged<String> onChanged;
  final String hint;

  bool get _isEmpty => value == null || value!.isEmpty;

  @override
  Widget build(BuildContext context) {
    return _AppPickerField(
      label: label,
      isEmpty: _isEmpty,
      suffixIcon: const Icon(Icons.calendar_today_rounded, size: 20, color: AppColors.textMuted),
      displayText: _isEmpty ? hint : value!,
      muted: _isEmpty,
      onTap: () async {
        final initial = !_isEmpty ? DateTime.tryParse(value!) : DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: initial ?? DateTime.now(),
          firstDate: DateTime(2015),
          lastDate: DateTime(2035),
        );
        if (picked != null) {
          onChanged(DateFormat('yyyy-MM-dd').format(picked));
        }
      },
    );
  }
}

class AppTimeField extends StatelessWidget {
  const AppTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint = 'Tap to select time',
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String hint;

  bool get _isEmpty => value.isEmpty;

  @override
  Widget build(BuildContext context) {
    return _AppPickerField(
      label: label,
      isEmpty: _isEmpty,
      suffixIcon: const Icon(Icons.schedule_rounded, size: 20, color: AppColors.textMuted),
      displayText: _isEmpty ? hint : value,
      muted: _isEmpty,
      onTap: () async {
        final parts = value.split(':');
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(
            hour: int.tryParse(parts.first) ?? 9,
            minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
          ),
        );
        if (picked != null) {
          onChanged(
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
          );
        }
      },
    );
  }
}

class _AppPickerField extends StatelessWidget {
  const _AppPickerField({
    required this.label,
    required this.isEmpty,
    required this.suffixIcon,
    required this.displayText,
    required this.muted,
    required this.onTap,
  });

  final String label;
  final bool isEmpty;
  final Widget suffixIcon;
  final String displayText;
  final bool muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: InputDecorator(
          isEmpty: isEmpty,
          decoration: appFieldDecoration(context, label: label, suffixIcon: suffixIcon),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              displayText,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: muted ? AppColors.textMuted : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays out form fields with consistent vertical spacing.
class AppFormColumn extends StatelessWidget {
  const AppFormColumn({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) spaced.add(const AppFormGap());
      spaced.add(children[i]);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced,
    );
  }
}

/// Footer buttons for form dialogs — full-width on narrow screens.
class AppFormActions extends StatelessWidget {
  const AppFormActions({
    super.key,
    required this.onCancel,
    required this.onSave,
    this.saveLabel = 'Save',
    this.cancelLabel = 'Cancel',
    this.leading,
    this.saving = false,
  });

  final VoidCallback onCancel;
  final VoidCallback onSave;
  final String saveLabel;
  final String cancelLabel;
  final Widget? leading;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (leading != null) ...[leading!, const SizedBox(height: 12)],
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: saving ? null : onCancel,
                  child: Text(cancelLabel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: saving ? null : onSave,
                  child: saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(saveLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Styled alert dialog for create/edit forms.
class AppFormDialog extends StatelessWidget {
  const AppFormDialog({
    super.key,
    required this.title,
    required this.fields,
    this.footer,
    this.actions,
  });

  final String title;
  final List<Widget> fields;
  final Widget? footer;
  final List<Widget>? actions;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<Widget> fields,
    Widget? footer,
    List<Widget>? actions,
  }) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => AppFormDialog(title: title, fields: fields, footer: footer, actions: actions),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width > 480 ? 420 : width - 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.textPrimary),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: AppFormColumn(children: fields),
              ),
            ),
            if (footer != null)
              footer!
            else if (actions != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Wrap(alignment: WrapAlignment.end, spacing: 8, children: actions!),
              ),
          ],
        ),
      ),
    );
  }
}
