import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/html_utils.dart';

/// Immutable character-level formatting attributes for the WYSIWYG editor.
class _CharFormat {
  final bool bold;
  final bool italic;
  final bool heading;

  const _CharFormat({
    this.bold = false,
    this.italic = false,
    this.heading = false,
  });

  static const _CharFormat plain = _CharFormat();

  _CharFormat copyWith({bool? bold, bool? italic, bool? heading}) {
    return _CharFormat(
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      heading: heading ?? this.heading,
    );
  }

  bool get hasInlineStyle => bold || italic || heading;

  @override
  bool operator ==(Object other) =>
      other is _CharFormat &&
      other.bold == bold &&
      other.italic == italic &&
      other.heading == heading;

  @override
  int get hashCode => Object.hash(bold, italic, heading);
}

class _ParsedRichContent {
  final String plainText;
  final List<_CharFormat> styles;

  const _ParsedRichContent(this.plainText, this.styles);
}

/// TextEditingController that renders live Bold, Italic, and Heading spans
/// directly inside the editor while keeping the editable text 100% free of raw HTML tags.
class _WysiwygRichController extends TextEditingController {
  List<_CharFormat> _styles = [];
  String _prevText = '';
  _CharFormat pendingFormat = _CharFormat.plain;
  final void Function(String htmlOutput) onHtmlChanged;
  bool _internalUpdate = false;

  _WysiwygRichController({
    required String initialRawContent,
    required this.onHtmlChanged,
  }) : super() {
    final parsed = parseRawToVisual(initialRawContent);
    _internalUpdate = true;
    text = parsed.plainText;
    _prevText = parsed.plainText;
    _styles = List<_CharFormat>.from(parsed.styles);
    _internalUpdate = false;
  }

  @override
  set value(TextEditingValue newValue) {
    if (!_internalUpdate && newValue.text != _prevText) {
      _reconcileStyles(_prevText, newValue.text);
      _prevText = newValue.text;
    }
    super.value = newValue;
    if (!_internalUpdate) {
      onHtmlChanged(toSemanticHtml());
    }
  }

  /// Parses JSON splits or HTML tags into clean plain text + matching visual styles.
  static _ParsedRichContent parseRawToVisual(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const _ParsedRichContent('', []);
    }

    // Handle structured JSON workout splits seamlessly without showing JSON or HTML tags.
    if (trimmed.startsWith('[')) {
      final clean = HtmlUtils.formatPlanContent(trimmed, fallback: '');
      return _ParsedRichContent(
        clean,
        List<_CharFormat>.filled(clean.length, _CharFormat.plain),
      );
    }

    // If no HTML tags appear at all, return plain text directly.
    if (!trimmed.contains('<') || !trimmed.contains('>')) {
      final clean = HtmlUtils.stripHtml(trimmed);
      return _ParsedRichContent(
        clean,
        List<_CharFormat>.filled(clean.length, _CharFormat.plain),
      );
    }

    final normalized = trimmed
        .replaceAll(RegExp(r'\r\n?'), '\n')
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<p[^>]*>', caseSensitive: false), '')
        .replaceAll(RegExp(r'</ul>|</ol>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<ul[^>]*>|<ol[^>]*>', caseSensitive: false), '')
        .replaceAll(RegExp(r'</li>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ');

    final outChars = <String>[];
    final outStyles = <_CharFormat>[];
    bool bold = false;
    bool italic = false;
    bool heading = false;

    final tagRegex = RegExp(r'<([^>]+)>');
    int lastIdx = 0;

    void appendDecodedText(String chunk) {
      if (chunk.isEmpty) return;
      final decoded = chunk
          .replaceAll('&nbsp;', ' ')
          .replaceAll('&amp;', '&')
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&quot;', '"')
          .replaceAll('&#39;', "'");
      final fmt = _CharFormat(bold: bold, italic: italic, heading: heading);
      for (int i = 0; i < decoded.length; i++) {
        final ch = decoded[i];
        outChars.add(ch);
        outStyles.add(ch == '\n' ? _CharFormat.plain : fmt);
      }
    }

    for (final m in tagRegex.allMatches(normalized)) {
      if (m.start > lastIdx) {
        appendDecodedText(normalized.substring(lastIdx, m.start));
      }
      final tagBody = (m.group(1) ?? '').trim().toLowerCase();
      final tagName = tagBody.split(RegExp(r'\s+')).first;
      if (tagName == 'b' || tagName == 'strong') {
        bold = true;
      } else if (tagName == '/b' || tagName == '/strong') {
        bold = false;
      } else if (tagName == 'i' || tagName == 'em') {
        italic = true;
      } else if (tagName == '/i' || tagName == '/em') {
        italic = false;
      } else if (tagName == 'h1' || tagName == 'h2' || tagName == 'h3' || tagName == 'h4') {
        heading = true;
      } else if (tagName == '/h1' || tagName == '/h2' || tagName == '/h3' || tagName == '/h4') {
        heading = false;
        if (outChars.isNotEmpty && outChars.last != '\n') {
          outChars.add('\n');
          outStyles.add(_CharFormat.plain);
        }
      }
      lastIdx = m.end;
    }
    if (lastIdx < normalized.length) {
      appendDecodedText(normalized.substring(lastIdx));
    }

    // Trim trailing whitespace/newlines cleanly while aligning _styles length.
    int endTrim = outChars.length;
    while (endTrim > 0 && (outChars[endTrim - 1] == '\n' || outChars[endTrim - 1] == ' ')) {
      endTrim--;
    }
    int startTrim = 0;
    while (startTrim < endTrim && (outChars[startTrim] == '\n' || outChars[startTrim] == ' ')) {
      startTrim++;
    }

    final finalStr = outChars.sublist(startTrim, endTrim).join();
    final finalStyles = outStyles.sublist(startTrim, endTrim);
    return _ParsedRichContent(finalStr, finalStyles);
  }

  /// Diffs oldText vs newText so insertions & deletions keep visual spans aligned cleanly.
  void _reconcileStyles(String oldText, String newText) {
    int prefix = 0;
    final minLen = oldText.length < newText.length ? oldText.length : newText.length;
    while (prefix < minLen && oldText.codeUnitAt(prefix) == newText.codeUnitAt(prefix)) {
      prefix++;
    }

    int oldSuffix = oldText.length;
    int newSuffix = newText.length;
    while (oldSuffix > prefix &&
        newSuffix > prefix &&
        oldText.codeUnitAt(oldSuffix - 1) == newText.codeUnitAt(newSuffix - 1)) {
      oldSuffix--;
      newSuffix--;
    }

    final insertedLen = newSuffix - prefix;
    final insertedFormats = List<_CharFormat>.generate(insertedLen, (i) {
      final ch = newText[prefix + i];
      if (ch == '\n') {
        // Auto-exit heading on newline for natural typing flow.
        pendingFormat = pendingFormat.copyWith(heading: false);
        return _CharFormat.plain;
      }
      return pendingFormat;
    });

    final nextStyles = <_CharFormat>[
      ..._styles.take(prefix),
      ...insertedFormats,
      ..._styles.skip(oldSuffix),
    ];

    if (nextStyles.length == newText.length) {
      _styles = nextStyles;
    } else {
      _styles = List<_CharFormat>.filled(newText.length, _CharFormat.plain);
    }
  }

  _CharFormat formatAtSelection() {
    if (!selection.isValid || text.isEmpty) return pendingFormat;
    if (selection.isCollapsed) return pendingFormat;
    final start = selection.start.clamp(0, _styles.length);
    if (start >= _styles.length) return pendingFormat;
    return _styles[start];
  }

  void toggleInlineStyle({bool bold = false, bool italic = false, bool heading = false}) {
    if (selection.isValid && !selection.isCollapsed) {
      final start = selection.start.clamp(0, _styles.length);
      final end = selection.end.clamp(0, _styles.length);
      if (start < end) {
        bool allSet = true;
        for (int i = start; i < end; i++) {
          final s = _styles[i];
          if ((bold && !s.bold) || (italic && !s.italic) || (heading && !s.heading)) {
            allSet = false;
            break;
          }
        }
        for (int i = start; i < end; i++) {
          _styles[i] = _styles[i].copyWith(
            bold: bold ? !allSet : null,
            italic: italic ? !allSet : null,
            heading: heading ? !allSet : null,
          );
        }
        onHtmlChanged(toSemanticHtml());
        notifyListeners();
        return;
      }
    }

    // If tapping Heading with collapsed cursor, apply to the whole current line cleanly.
    if (heading && selection.isValid && text.isNotEmpty) {
      final cursor = selection.start.clamp(0, text.length);
      final lineStart = cursor == 0 ? 0 : (text.lastIndexOf('\n', cursor - 1) + 1);
      final nextNl = text.indexOf('\n', cursor);
      final lineEnd = nextNl == -1 ? text.length : nextNl;
      if (lineStart < lineEnd) {
        bool allHeading = true;
        for (int i = lineStart; i < lineEnd; i++) {
          if (!_styles[i].heading) {
            allHeading = false;
            break;
          }
        }
        for (int i = lineStart; i < lineEnd; i++) {
          _styles[i] = _styles[i].copyWith(heading: !allHeading);
        }
        pendingFormat = pendingFormat.copyWith(heading: !allHeading);
        onHtmlChanged(toSemanticHtml());
        notifyListeners();
        return;
      }
    }

    pendingFormat = pendingFormat.copyWith(
      bold: bold ? !pendingFormat.bold : null,
      italic: italic ? !pendingFormat.italic : null,
      heading: heading ? !pendingFormat.heading : null,
    );
    notifyListeners();
  }

  void insertBulletPrefix({required bool numbered}) {
    final cur = selection.isValid ? selection.start.clamp(0, text.length) : text.length;
    final lineStart = cur == 0 ? 0 : (text.lastIndexOf('\n', cur - 1) + 1);

    String prefix = '• ';
    if (numbered) {
      int nextNum = 1;
      if (lineStart > 1) {
        final prevLineStart = lineStart <= 1
            ? 0
            : (text.lastIndexOf('\n', lineStart - 2) + 1);
        final prevLine = text.substring(prevLineStart, lineStart - 1).trimLeft();
        final numMatch = RegExp(r'^(\d+)\.\s').firstMatch(prevLine);
        if (numMatch != null) {
          nextNum = (int.tryParse(numMatch.group(1) ?? '1') ?? 1) + 1;
        }
      }
      prefix = '$nextNum. ';
    }

    // If current line already starts with bullet/number prefix when toggling bullet, don't duplicate.
    final lineTail = text.substring(lineStart);
    if (!numbered && lineTail.startsWith('• ')) {
      final updated = text.replaceRange(lineStart, lineStart + 2, '');
      final nextStyles = [
        ..._styles.take(lineStart),
        ..._styles.skip(lineStart + 2),
      ];
      _internalUpdate = true;
      _styles = nextStyles;
      _prevText = updated;
      value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(
          offset: (cur - 2).clamp(0, updated.length),
        ),
      );
      _internalUpdate = false;
      onHtmlChanged(toSemanticHtml());
      return;
    }

    final insertPrefix = (cur > 0 && lineStart == cur && text[cur - 1] != '\n')
        ? '\n$prefix'
        : prefix;
    final insertAt = (cur > 0 && lineStart == cur) ? cur : lineStart;
    final updated = text.replaceRange(insertAt, insertAt, insertPrefix);
    final insertedFmt = List<_CharFormat>.filled(insertPrefix.length, _CharFormat.plain);
    final nextStyles = [
      ..._styles.take(insertAt),
      ...insertedFmt,
      ..._styles.skip(insertAt),
    ];

    _internalUpdate = true;
    _styles = nextStyles;
    _prevText = updated;
    value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(
        offset: (insertAt + insertPrefix.length).clamp(0, updated.length),
      ),
    );
    _internalUpdate = false;
    onHtmlChanged(toSemanticHtml());
  }

  void insertNewLineBulletOrBreak() {
    final cur = selection.isValid ? selection.start.clamp(0, text.length) : text.length;
    final updated = text.replaceRange(cur, cur, '\n• ');
    final nextStyles = [
      ..._styles.take(cur),
      _CharFormat.plain,
      _CharFormat.plain,
      _CharFormat.plain,
      ..._styles.skip(cur),
    ];
    _internalUpdate = true;
    _styles = nextStyles;
    _prevText = updated;
    value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: cur + 3),
    );
    _internalUpdate = false;
    onHtmlChanged(toSemanticHtml());
  }

  void clearAllFormatting() {
    if (selection.isValid && !selection.isCollapsed) {
      final start = selection.start.clamp(0, _styles.length);
      final end = selection.end.clamp(0, _styles.length);
      for (int i = start; i < end; i++) {
        _styles[i] = _CharFormat.plain;
      }
    } else {
      _styles = List<_CharFormat>.filled(text.length, _CharFormat.plain);
      pendingFormat = _CharFormat.plain;
    }
    onHtmlChanged(toSemanticHtml());
    notifyListeners();
  }

  /// Builds live styled TextSpans for both the live TextField & Preview tab.
  TextSpan buildStyledSpan({TextStyle? baseStyle}) {
    final defaultStyle = baseStyle ??
        const TextStyle(
          fontSize: 14,
          height: 1.5,
          color: AppColors.textMain,
        );
    if (text.isEmpty) {
      return TextSpan(text: '', style: defaultStyle);
    }

    final spans = <TextSpan>[];
    int idx = 0;
    while (idx < text.length) {
      final fmt = idx < _styles.length ? _styles[idx] : _CharFormat.plain;
      int end = idx + 1;
      while (end < text.length) {
        final nextFmt = end < _styles.length ? _styles[end] : _CharFormat.plain;
        if (nextFmt != fmt) break;
        end++;
      }

      spans.add(
        TextSpan(
          text: text.substring(idx, end),
          style: defaultStyle.copyWith(
            fontWeight:
                (fmt.bold || fmt.heading) ? FontWeight.w800 : defaultStyle.fontWeight,
            fontStyle: fmt.italic ? FontStyle.italic : FontStyle.normal,
            fontSize: fmt.heading
                ? (defaultStyle.fontSize ?? 14) + 3
                : defaultStyle.fontSize,
            color: fmt.heading
                ? const Color(0xFF162839)
                : defaultStyle.color,
          ),
        ),
      );
      idx = end;
    }

    return TextSpan(style: defaultStyle, children: spans);
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    // Keep live visual rich spans directly inside the editor.
    return buildStyledSpan(baseStyle: style);
  }

  static String _escapeHtml(String s) {
    return s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
  }

  /// Exports styled visual text into clean semantic HTML for DB/web compatibility.
  String toSemanticHtml() {
    if (text.trim().isEmpty) return '';

    final lines = text.split('\n');
    final out = StringBuffer();
    int offset = 0;
    bool inUl = false;

    String renderRange(int start, int end) {
      if (start >= end) return '';
      final sb = StringBuffer();
      int i = start;
      while (i < end) {
        final fmt = i < _styles.length ? _styles[i] : _CharFormat.plain;
        int j = i + 1;
        while (j < end) {
          final next = j < _styles.length ? _styles[j] : _CharFormat.plain;
          if (next.bold != fmt.bold || next.italic != fmt.italic) break;
          j++;
        }
        String chunk = _escapeHtml(text.substring(i, j));
        if (fmt.bold) chunk = '<b>$chunk</b>';
        if (fmt.italic) chunk = '<i>$chunk</i>';
        sb.write(chunk);
        i = j;
      }
      return sb.toString();
    }

    for (int l = 0; l < lines.length; l++) {
      final line = lines[l];
      final lineStart = offset;
      final lineEnd = offset + line.length;
      offset = lineEnd + 1; // skip \n

      final trimmedLine = line.trim();
      if (trimmedLine.isEmpty) {
        if (inUl) {
          out.write('</ul>');
          inUl = false;
        }
        continue;
      }

      if (trimmedLine.startsWith('• ')) {
        if (!inUl) {
          out.write('<ul>');
          inUl = true;
        }
        final bulletOffset = lineStart + line.indexOf('• ') + 2;
        out.write('<li>${renderRange(bulletOffset, lineEnd)}</li>');
        continue;
      }

      if (inUl) {
        out.write('</ul>');
        inUl = false;
      }

      bool lineIsHeading = lineEnd > lineStart;
      for (int k = lineStart; k < lineEnd; k++) {
        if (k >= _styles.length || !_styles[k].heading) {
          lineIsHeading = false;
          break;
        }
      }

      if (lineIsHeading) {
        out.write('<h3>${renderRange(lineStart, lineEnd)}</h3>');
      } else {
        out.write('<p>${renderRange(lineStart, lineEnd)}</p>');
      }
    }

    if (inUl) {
      out.write('</ul>');
    }

    return out.toString();
  }
}

/// Visual WYSIWYG Rich Text Editor for Workout and Diet plans.
/// Users edit clean formatted text (Bold, Italic, Heading, Bullet, Numbered)
/// with ZERO raw HTML tags shown inside the editor.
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
  late final _WysiwygRichController _wysiwygCtrl;
  bool _previewMode = false;

  @override
  void initState() {
    super.initState();
    _wysiwygCtrl = _WysiwygRichController(
      initialRawContent: widget.controller.text,
      onHtmlChanged: (html) {
        if (widget.controller.text != html) {
          widget.controller.text = html;
        }
      },
    )..addListener(_onWysiwygChanged);
  }

  void _onWysiwygChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _wysiwygCtrl.removeListener(_onWysiwygChanged);
    _wysiwygCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeFmt = _wysiwygCtrl.formatAtSelection();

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
              // Rich text WYSIWYG toolbar (applies visual styling, never raw HTML tags)
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(11)),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    border:
                        Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _ToolbarBtn(
                          tooltip: 'Bold',
                          label: 'B',
                          isBold: true,
                          active: activeFmt.bold,
                          onTap: () => _wysiwygCtrl.toggleInlineStyle(bold: true),
                        ),
                        _ToolbarBtn(
                          tooltip: 'Italic',
                          label: 'I',
                          isItalic: true,
                          active: activeFmt.italic,
                          onTap: () =>
                              _wysiwygCtrl.toggleInlineStyle(italic: true),
                        ),
                        _ToolbarBtn(
                          tooltip: 'Heading',
                          label: 'H',
                          isBold: true,
                          active: activeFmt.heading,
                          onTap: () =>
                              _wysiwygCtrl.toggleInlineStyle(heading: true),
                        ),
                        const SizedBox(width: 4),
                        _ToolbarBtn(
                          tooltip: 'Bullet List',
                          icon: Icons.format_list_bulleted,
                          onTap: () =>
                              _wysiwygCtrl.insertBulletPrefix(numbered: false),
                        ),
                        _ToolbarBtn(
                          tooltip: 'New Bullet Item',
                          icon: Icons.subdirectory_arrow_right,
                          onTap: _wysiwygCtrl.insertNewLineBulletOrBreak,
                        ),
                        _ToolbarBtn(
                          tooltip: 'Numbered List',
                          icon: Icons.format_list_numbered,
                          onTap: () =>
                              _wysiwygCtrl.insertBulletPrefix(numbered: true),
                        ),
                        const SizedBox(width: 6),
                        _ToolbarBtn(
                          tooltip: 'Clear Formatting',
                          icon: Icons.format_clear,
                          onTap: _wysiwygCtrl.clearAllFormatting,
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
                  child: _wysiwygCtrl.text.trim().isEmpty
                      ? const Text(
                          'Nothing written yet. Switch to Write tab to compose details.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF94A3B8),
                          ),
                        )
                      : SelectableText.rich(
                          _wysiwygCtrl.buildStyledSpan(
                            baseStyle: const TextStyle(
                              fontSize: 14,
                              height: 1.55,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                )
              else
                TextField(
                  controller: _wysiwygCtrl,
                  minLines: widget.minLines,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.55,
                    color: AppColors.textMain,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle:
                        const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Select text or toggle B, I, H, • or 1. to format visually without HTML tags.',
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
  final bool active;
  final VoidCallback onTap;

  const _ToolbarBtn({
    required this.tooltip,
    this.label,
    this.icon,
    this.isBold = false,
    this.isItalic = false,
    this.active = false,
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
            color: active ? const Color(0xFF162839) : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: active ? const Color(0xFF162839) : const Color(0xFFE2E8F0),
            ),
          ),
          child: icon != null
              ? Icon(
                  icon,
                  size: 16,
                  color: active ? Colors.white : const Color(0xFF334155),
                )
              : Text(
                  label ?? '',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
                    fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
                    color: active ? Colors.white : const Color(0xFF1E293B),
                  ),
                ),
        ),
      ),
    );
  }
}
