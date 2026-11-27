import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

/// Bordered rounded text field matching the Figma design system:
/// subtle integrated label above the input value, optional password toggle,
/// and inline validation support.
class XfxTextField extends StatefulWidget {
  const XfxTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.validator,
    this.onChanged,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.prefixText,
    this.suffix,
    this.inputFormatters,
    this.autofillHints,
    this.onTap,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final int maxLines;
  final String? prefixText;
  final Widget? suffix;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final VoidCallback? onTap;

  @override
  State<XfxTextField> createState() => _XfxTextFieldState();
}

class _XfxTextFieldState extends State<XfxTextField> {
  late bool _obscured = widget.obscureText;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    Widget? effectiveSuffix = widget.suffix;
    if (widget.obscureText) {
      effectiveSuffix = TextButton(
        onPressed: () => setState(() => _obscured = !_obscured),
        child: Text(
          _obscured ? 'Show' : 'Hide',
          style: typography.buttonCompact.copyWith(color: colors.textPrimary),
        ),
      );
    }

    return TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      onChanged: widget.onChanged,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      obscureText: widget.obscureText ? _obscured : false,
      readOnly: widget.readOnly,
      enabled: widget.enabled,
      maxLines: widget.maxLines,
      inputFormatters: widget.inputFormatters,
      autofillHints: widget.autofillHints,
      onTap: widget.onTap,
      style: typography.inputValue,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        prefixText: widget.prefixText,
        prefixStyle: typography.inputValue,
        suffixIcon: effectiveSuffix,
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
    );
  }
}
