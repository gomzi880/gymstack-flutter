import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/html_utils.dart';

/// Lightweight, dependency-free Rich Text HTML Editor with formatting toolbar
/// and live Write / Preview tabs for Workout and Diet descriptions.
class RichTextEditorField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hintText;
  final int minLines;

  const RichTextEditorField({
    super.key,
    required this.controller,
    this.label = 'Plan Details (Rich Text Editor)',
    this.hintText = 'Enter structured exercises, sets, reps, or meal schedule...',
    this.minLines = 10,
  });

  @override
  State<RichTextEditorField> createState() => _RichTextEditorFieldState();
}

class _RichTextEditorFieldState extends State<RichTextEditorField> {
  bool _previewMode = false;

  void _wrapSelection(String openTag, String closeTag, String placeholder) {
    final text = widget.controller.text;
    final sel = widget.controller.selection;
    final hasSelection = sel.isValid && !sel.isCollapsed;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;

    final inner = hasSelection ? text.substring(start, end) : placeholder;
    final inserted = '$openTag$inner$closeTag';
    final updated = text.replaceRange(start, end, inserted);

    widget.controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + inserted.length),
    );
    setState(() {});
  }

  void _insertLinePrefix(String prefix) {
    final text = widget.controller.text;
    final sel = widget.controller.selection;
    final cursor = sel.isValid ? sel.start : text.length;
    final needsNewline = cursor > 0 && text[cursor - 1] != '\n';
    final inserted = '${needsNewline ? '\n' : ''}$prefix';
    final updated = text.replaceRange(cursor, cursor, inserted);
    widget.controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: cursor + inserted.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final previewText = HtmlUtils.formatPlanContent(
      widget.controller.text,
      fallback: 'Nothing written yet. Switch to Write tab to compose details.',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF344054),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ModeChip(
                    label: 'Write',
                    selected: !_previewMode,
                    onTap: () => setState(() => _previewMode = false),
                  ),
                  _ModeChip(
                    label: 'Preview',
                    selected: _previewMode,
                    onTap: () => setState(() => _previewMode = true),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD0D5DD)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Rich text formatting toolbar
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _ToolbarBtn(
                          tooltip: 'Bold',
                          label: 'B',
                          isBold: true,
                          onTap: () => _wrapSelection('<b>', '</b>', 'Bold Text'),
                        ),
                        _ToolbarBtn(
                          tooltip: 'Italic',
                          label: 'I',
                          isItalic: true,
                          onTap: () => _wrapSelection('<i>', '</i>', 'Italic'),
                        ),
                        _ToolbarBtn(
                          tooltip: 'Heading',
                          label: 'H3',
                          onTap: () => _wrapSelection('<h3>', '</h3>', 'Section Title'),
                        ),
                        const SizedBox(width: 4),
                        _ToolbarBtn(
                          tooltip: 'Bullet Item',
                          icon: Icons.format_list_bulleted,
                          onTap: () => _insertLinePrefix('<li></li>'),
                        ),
                        _ToolbarBtn(
                          tooltip: 'Line Break / Step',
                          icon: Icons.subdirectory_arrow_right,
                          onTap: () => _insertLinePrefix('• '),
                        ),
                        _ToolbarBtn(
                          tooltip: 'Numbered 1.',
                          icon: Icons.format_list_numbered,
                          onTap: () => _insertLinePrefix('1. '),
                        ),
                        _ToolbarBtn(
                          tooltip: 'Paragraph',
                          label: '¶',
                          onTap: () => _wrapSelection('<p>', '</p>', 'Notes'),
                        ),
                        const SizedBox(width: 6),
                        _ToolbarBtn(
                          tooltip: 'Clear Formatting Tags',
                          icon: Icons.format_clear,
                          onTap: () {
                            final stripped = HtmlUtils.formatPlanContent(
                              widget.controller.text,
                              fallback: '',
                            );
                            widget.controller.text = stripped;
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_previewMode)
                Container(
                  constraints: const BoxConstraints(minHeight: 200),
                  padding: const EdgeInsets.all(14),
                  child: SelectableText(
                    previewText,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                )
              else
                TextField(
                  controller: widget.controller,
                  minLines: widget.minLines,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: AppColors.textMain,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tip: Select text and tap B, H3, or Bullet to format HTML rich content. Use Preview to inspect layout.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF162839) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class _ToolbarBtn extends StatelessWidget {
  final String tooltip;
  final String? label;
  final IconData? icon;
  final bool isBold;
  final bool isItalic;
  final VoidCallback onTap;

  const _ToolbarBtn({
    required this.tooltip,
    this.label,
    this.icon,
    this.isBold = false,
    this.isItalic = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: icon != null
              ? Icon(icon, size: 16, color: const Color(0xFF334155))
              : Text(
                  label ?? '',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
                    fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
                    color: const Color(0xFF1E293B),
                  ),
                ),
        ),
      ),
    );
  }
}
