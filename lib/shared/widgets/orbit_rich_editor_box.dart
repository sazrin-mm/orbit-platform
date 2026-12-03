// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Built-in academic & mathematical equation preset (Word Equation Gallery parity).
class OrbitBuiltInEquation {
  final String title;
  final String previewFormula;
  final String insertText;
  final String category;

  const OrbitBuiltInEquation({
    required this.title,
    required this.previewFormula,
    required this.insertText,
    this.category = 'Built-In',
  });
}

/// Interactive visual table model embedded inside [OrbitRichEditorBox].
class _RichEditorTableBlock {
  final String id;
  bool hasHeader;
  final List<List<TextEditingController>> cells;

  _RichEditorTableBlock({
    required this.id,
    this.hasHeader = true,
    required this.cells,
  });

  int get rowCount => cells.length;
  int get colCount => cells.isEmpty ? 0 : cells.first.length;

  void dispose() {
    for (final row in cells) {
      for (final ctrl in row) {
        ctrl.dispose();
      }
    }
  }

  String toMarkdown() {
    if (cells.isEmpty || colCount == 0) return '';
    final buf = StringBuffer();
    for (int r = 0; r < cells.length; r++) {
      final rowValues = cells[r]
          .map((c) => c.text.replaceAll('\n', ' ').replaceAll('|', '/').trim())
          .toList();
      buf.writeln('| ${rowValues.join(' | ')} |');
      if (r == 0 && hasHeader) {
        final sep = List.generate(colCount, (_) => '---').join(' | ');
        buf.writeln('| $sep |');
      }
    }
    return buf.toString().trimRight();
  }
}

/// Authoritative Rich Text Formatting Toolbar with Built-In Equations Gallery,
/// Interactive Visual Table Builder, Comprehensive Mathematical Operators & Functions,
/// and Drag-and-Drop File Attachments Dropzone for ORBIT.
class OrbitRichEditorBox extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hintText;
  final int minLines;
  final bool compact;
  final bool readOnly;
  final List<String> initialAttachments;
  final ValueChanged<List<String>>? onAttachmentsChanged;
  final ValueChanged<String>? onChanged;
  final String? autosaveStatus;

  const OrbitRichEditorBox({
    super.key,
    required this.controller,
    required this.label,
    this.hintText = 'Type comprehensive evaluation observations and required corrections...',
    this.minLines = 4,
    this.compact = false,
    this.readOnly = false,
    this.initialAttachments = const [],
    this.onAttachmentsChanged,
    this.onChanged,
    this.autosaveStatus,
  });

  @override
  State<OrbitRichEditorBox> createState() => _OrbitRichEditorBoxState();
}

class _OrbitRichEditorBoxState extends State<OrbitRichEditorBox> {
  bool _showMathToolbar = false;
  String _selectedMathCategory = 'All';
  bool _discussionSubscription = true;
  TextAlign _textAlign = TextAlign.left;
  late List<String> _attachedFiles;

  // Dedicated prose controller + visual interactive table blocks
  late final TextEditingController _proseController;
  final List<_RichEditorTableBlock> _tables = [];
  bool _isSyncingMaster = false;

  // Undo / Redo history stack
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  String _lastRecordedText = '';
  bool _isApplyingHistory = false;

  static const List<OrbitBuiltInEquation> _builtInEquations = [
    OrbitBuiltInEquation(
      title: 'Area of Circle',
      previewFormula: 'A = πr²',
      insertText: 'A = πr²',
    ),
    OrbitBuiltInEquation(
      title: 'Binomial Theorem',
      previewFormula: '(x + a)ⁿ = ∑(k=0..n) [n choose k] xᵏaⁿ⁻ᵏ',
      insertText: '(x + a)ⁿ = ∑_{k=0}^{n} C(n,k) xᵏ aⁿ⁻ᵏ',
    ),
    OrbitBuiltInEquation(
      title: 'Expansion of a Sum',
      previewFormula: '(1 + x)ⁿ = 1 + nx/1! + n(n−1)x²/2! + ···',
      insertText: '(1 + x)ⁿ = 1 + (nx / 1!) + [n(n − 1)x² / 2!] + ···',
    ),
    OrbitBuiltInEquation(
      title: 'Fourier Series',
      previewFormula: 'f(x) = a₀ + ∑(n=1..∞) (aₙ cos(nπx/L) + bₙ sin(nπx/L))',
      insertText: 'f(x) = a₀ + ∑_{n=1}^{∞} [aₙ cos(nπx / L) + bₙ sin(nπx / L)]',
    ),
    OrbitBuiltInEquation(
      title: 'Quadratic Formula',
      previewFormula: 'x = (−b ± √(b² − 4ac)) ÷ 2a',
      insertText: 'x = (−b ± √(b² − 4ac)) ÷ (2a)',
    ),
    OrbitBuiltInEquation(
      title: 'Multiple Linear Regression (OLS)',
      previewFormula: 'Yᵢ = β₀ + β₁X₁ᵢ + β₂X₂ᵢ + ··· + βₖXₖᵢ + εᵢ',
      insertText: 'Yᵢ = β₀ + β₁X₁ᵢ + β₂X₂ᵢ + ··· + βₖXₖᵢ + εᵢ',
      category: 'Statistical & Research',
    ),
    OrbitBuiltInEquation(
      title: 'Sample Standard Deviation',
      previewFormula: 's = √[ ∑(xᵢ − x̄)² ÷ (n − 1) ]',
      insertText: 's = √[ ∑(xᵢ − x̄)² ÷ (n − 1) ]',
      category: 'Statistical & Research',
    ),
    OrbitBuiltInEquation(
      title: 'Chi-Square & t-Statistic',
      previewFormula: 'χ² = ∑[(Oᵢ − Eᵢ)² ÷ Eᵢ]  |  t = (x̄ − μ₀) ÷ (s / √n)',
      insertText: 'χ² = ∑[(Oᵢ − Eᵢ)² ÷ Eᵢ]',
      category: 'Statistical & Research',
    ),
    OrbitBuiltInEquation(
      title: 'PLS-SEM Effect Size & AVE',
      previewFormula: 'f² = (R²_incl − R²_excl) ÷ (1 − R²_incl)  |  AVE = (∑λᵢ²) ÷ n',
      insertText: 'f² = (R²_included − R²_excluded) ÷ (1 − R²_included)',
      category: 'Statistical & Research',
    ),
  ];

  static const Map<String, List<String>> _categorizedMathSymbols = {
    'Operators': [
      '+', '−', '×', '÷', '=', '≠', '±', '∓', '<', '>', '≤', '≥',
      '≈', '≡', '∝', '/', '%', '‰', '( )', '[ ]', '{ }', '|x|', '∴', '∵',
    ],
    'Powers & Calculus': [
      '½', '⅓', '¼', '¾', 'x²', 'x³', 'xⁿ', 'xᵢ', 'x̄', 'ŷ',
      '√', '∛', '∑', '∏', '∫', '∬', '∂', '∆', '∇', '∞', '°',
    ],
    'Functions & Stats': [
      'f(x)', 'log', 'ln', 'exp', 'lim', 'sin', 'cos', 'tan',
      'R²', 'ΔR²', 'f²', 'Q²', 'χ²', 't-stat', 'F-stat',
      'p < .05', 'p < .01', 'p < .001', 'H₀', 'H₁', 'AVE', 'CR', 'HTMT',
    ],
    'Greek & Logic': [
      'α', 'β', 'γ', 'δ', 'ε', 'θ', 'λ', 'μ', 'ρ', 'σ', 'σ²', 'τ', 'φ', 'ω', 'π',
      '∈', '∉', '⊆', '∪', '∩', '∀', '∃', '→', '⇒', '⇔',
    ],
  };

  List<String> get _activeMathSymbols {
    if (_selectedMathCategory == 'All') {
      return _categorizedMathSymbols.values.expand((list) => list).toList();
    }
    return _categorizedMathSymbols[_selectedMathCategory] ?? const [];
  }

  @override
  void initState() {
    super.initState();
    _attachedFiles = List<String>.from(widget.initialAttachments);
    _proseController = TextEditingController();
    _loadFromMasterText(widget.controller.text);
    _lastRecordedText = widget.controller.text;
    _undoStack.add(_lastRecordedText);
    _proseController.addListener(_onProseEdited);
    widget.controller.addListener(_onMasterControllerChanged);
  }

  @override
  void didUpdateWidget(covariant OrbitRichEditorBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onMasterControllerChanged);
      _loadFromMasterText(widget.controller.text);
      _lastRecordedText = widget.controller.text;
      _undoStack
        ..clear()
        ..add(_lastRecordedText);
      _redoStack.clear();
      widget.controller.addListener(_onMasterControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onMasterControllerChanged);
    _proseController.removeListener(_onProseEdited);
    _proseController.dispose();
    for (final t in _tables) {
      t.dispose();
    }
    super.dispose();
  }

  bool _isTableLine(String line) {
    final trimmed = line.trim();
    return trimmed.startsWith('|') && trimmed.endsWith('|') && trimmed.length >= 3;
  }

  bool _isDividerRow(List<String> cells) {
    if (cells.isEmpty) return false;
    return cells.every((c) {
      final clean = c.trim();
      return clean.isNotEmpty && RegExp(r'^:?-{2,}:?$').hasMatch(clean);
    });
  }

  List<String> _parsePipeRow(String line) {
    var trimmed = line.trim();
    if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
    if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
    return trimmed.split('|').map((s) => s.trim()).toList();
  }

  /// Parses `rawText` into prose text + visual `_RichEditorTableBlock` instances.
  void _loadFromMasterText(String rawText) {
    for (final t in _tables) {
      t.dispose();
    }
    _tables.clear();

    final lines = rawText.split('\n');
    final proseLines = <String>[];
    int i = 0;
    int tableCounter = 0;

    while (i < lines.length) {
      if (_isTableLine(lines[i])) {
        final tableLines = <String>[];
        while (i < lines.length && _isTableLine(lines[i])) {
          tableLines.add(lines[i]);
          i++;
        }
        if (tableLines.isNotEmpty) {
          final parsedRows = tableLines.map(_parsePipeRow).toList();
          bool hasHeader = false;
          final dataRows = <List<String>>[];
          for (int r = 0; r < parsedRows.length; r++) {
            if (r == 1 && _isDividerRow(parsedRows[r])) {
              hasHeader = true;
              continue;
            }
            if (_isDividerRow(parsedRows[r])) continue;
            dataRows.add(parsedRows[r]);
          }
          if (dataRows.isNotEmpty) {
            final maxCols = dataRows.fold<int>(1, (prev, row) => row.length > prev ? row.length : prev);
            final controllers = dataRows.map((row) {
              return List.generate(maxCols, (c) {
                final val = c < row.length ? row[c] : '';
                final ctrl = TextEditingController(text: val);
                ctrl.addListener(_onTableCellEdited);
                return ctrl;
              });
            }).toList();
            _tables.add(
              _RichEditorTableBlock(
                id: 'TBL-${DateTime.now().microsecondsSinceEpoch}-${tableCounter++}',
                hasHeader: hasHeader,
                cells: controllers,
              ),
            );
            continue;
          }
        }
      } else {
        proseLines.add(lines[i]);
        i++;
      }
    }

    var cleanProse = proseLines.join('\n');
    if (_tables.isNotEmpty) {
      cleanProse = cleanProse.trimRight();
    }
    _isSyncingMaster = true;
    _proseController.value = TextEditingValue(
      text: cleanProse,
      selection: TextSelection.collapsed(offset: cleanProse.length),
    );
    _isSyncingMaster = false;
  }

  String _composeMasterText() {
    final prose = _proseController.text;
    if (_tables.isEmpty) return prose;
    final buf = StringBuffer(prose.trimRight());
    for (final tbl in _tables) {
      if (buf.isNotEmpty) buf.write('\n\n');
      buf.write(tbl.toMarkdown());
    }
    return buf.toString();
  }

  void _onProseEdited() {
    if (_isSyncingMaster) return;
    _syncMasterFromParts();
  }

  void _onTableCellEdited() {
    if (_isSyncingMaster) return;
    _syncMasterFromParts();
  }

  void _syncMasterFromParts() {
    final composed = _composeMasterText();
    _isSyncingMaster = true;
    if (widget.controller.text != composed) {
      widget.controller.value = TextEditingValue(
        text: composed,
        selection: TextSelection.collapsed(offset: composed.length),
      );
    }
    _isSyncingMaster = false;
    _recordHistoryAndNotify(composed);
  }

  void _onMasterControllerChanged() {
    if (_isSyncingMaster) return;
    final current = widget.controller.text;
    if (current == _composeMasterText()) return;
    _loadFromMasterText(current);
    _recordHistoryAndNotify(current);
  }

  void _recordHistoryAndNotify(String current) {
    if (!_isApplyingHistory && current != _lastRecordedText) {
      if (_undoStack.isEmpty || _undoStack.last != current) {
        _undoStack.add(current);
        if (_undoStack.length > 50) {
          _undoStack.removeAt(0);
        }
      }
      _redoStack.clear();
      _lastRecordedText = current;
    }
    if (mounted) setState(() {});
    widget.onChanged?.call(current);
  }

  void _undo() {
    if (widget.readOnly || _undoStack.length <= 1) return;
    _isApplyingHistory = true;
    final current = _undoStack.removeLast();
    _redoStack.add(current);
    final prev = _undoStack.last;
    _lastRecordedText = prev;
    _loadFromMasterText(prev);
    _isSyncingMaster = true;
    widget.controller.value = TextEditingValue(
      text: prev,
      selection: TextSelection.collapsed(offset: prev.length),
    );
    _isSyncingMaster = false;
    _isApplyingHistory = false;
    setState(() {});
    widget.onChanged?.call(prev);
  }

  void _redo() {
    if (widget.readOnly || _redoStack.isEmpty) return;
    _isApplyingHistory = true;
    final next = _redoStack.removeLast();
    _undoStack.add(next);
    _lastRecordedText = next;
    _loadFromMasterText(next);
    _isSyncingMaster = true;
    widget.controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    _isSyncingMaster = false;
    _isApplyingHistory = false;
    setState(() {});
    widget.onChanged?.call(next);
  }

  int get _wordCount {
    final text = widget.controller.text.replaceAll('|', ' ').replaceAll('---', ' ').trim();
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length;
  }

  void _insertSymbol(String symbol) {
    if (widget.readOnly) return;
    final text = _proseController.text;
    final selection = _proseController.selection;
    if (selection.isValid && selection.start >= 0 && selection.end <= text.length) {
      final newText = text.replaceRange(selection.start, selection.end, symbol);
      _proseController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: selection.start + symbol.length),
      );
    } else {
      final sep = text.isEmpty || text.endsWith(' ') || text.endsWith('\n') ? '' : ' ';
      final newText = '$text$sep$symbol';
      _proseController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
    }
  }

  void _formatWrap(String prefix, String suffix) {
    if (widget.readOnly) return;
    final text = _proseController.text;
    final sel = _proseController.selection;
    if (sel.isValid && sel.start >= 0 && sel.end > sel.start && sel.end <= text.length) {
      final selected = text.substring(sel.start, sel.end);
      final newText = text.replaceRange(sel.start, sel.end, '$prefix$selected$suffix');
      _proseController.value = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: sel.start + prefix.length,
          extentOffset: sel.end + prefix.length,
        ),
      );
    } else {
      _insertSymbol('$prefix$suffix');
    }
  }

  void _clearFormatting() {
    if (widget.readOnly) return;
    final cleaned = _proseController.text
        .replaceAll('**', '')
        .replaceAll('~~', '')
        .replaceAll('<u>', '')
        .replaceAll('</u>', '')
        .replaceAll('<sup>', '')
        .replaceAll('</sup>', '')
        .replaceAll('<sub>', '')
        .replaceAll('</sub>', '');
    _proseController.value = TextEditingValue(
      text: cleaned,
      selection: TextSelection.collapsed(offset: cleaned.length),
    );
  }

  /// Inserts a real interactive visual table grid directly into the Rich Editor canvas.
  void _insertVisualTable({
    required int dataRows,
    required int cols,
    bool withHeader = true,
    List<String>? customHeaders,
    List<List<String>>? presetRows,
  }) {
    if (widget.readOnly) return;
    final allRows = <List<TextEditingController>>[];

    if (withHeader) {
      final headerCtrls = List.generate(cols, (c) {
        final label = (customHeaders != null && c < customHeaders.length)
            ? customHeaders[c]
            : 'Column ${c + 1}';
        final ctrl = TextEditingController(text: label);
        ctrl.addListener(_onTableCellEdited);
        return ctrl;
      });
      allRows.add(headerCtrls);
    }

    if (presetRows != null && presetRows.isNotEmpty) {
      for (final row in presetRows) {
        final rowCtrls = List.generate(cols, (c) {
          final val = c < row.length ? row[c] : '';
          final ctrl = TextEditingController(text: val);
          ctrl.addListener(_onTableCellEdited);
          return ctrl;
        });
        allRows.add(rowCtrls);
      }
    } else {
      for (int r = 0; r < dataRows; r++) {
        final rowCtrls = List.generate(cols, (c) {
          final ctrl = TextEditingController(text: '');
          ctrl.addListener(_onTableCellEdited);
          return ctrl;
        });
        allRows.add(rowCtrls);
      }
    }

    setState(() {
      _tables.add(
        _RichEditorTableBlock(
          id: 'TBL-${DateTime.now().microsecondsSinceEpoch}-${_tables.length}',
          hasHeader: withHeader,
          cells: allRows,
        ),
      );
    });
    _syncMasterFromParts();
  }

  void _addTableRow(_RichEditorTableBlock table) {
    if (widget.readOnly) return;
    final cols = table.colCount;
    final newRow = List.generate(cols, (_) {
      final ctrl = TextEditingController(text: '');
      ctrl.addListener(_onTableCellEdited);
      return ctrl;
    });
    setState(() {
      table.cells.add(newRow);
    });
    _syncMasterFromParts();
  }

  void _removeTableRow(_RichEditorTableBlock table) {
    if (widget.readOnly) return;
    final minRows = table.hasHeader ? 2 : 1;
    if (table.rowCount <= minRows) return;
    final removed = table.cells.removeLast();
    for (final c in removed) {
      c.dispose();
    }
    setState(() {});
    _syncMasterFromParts();
  }

  void _addTableColumn(_RichEditorTableBlock table) {
    if (widget.readOnly || table.colCount >= 8) return;
    final nextColNum = table.colCount + 1;
    for (int r = 0; r < table.cells.length; r++) {
      final ctrl = TextEditingController(
        text: (r == 0 && table.hasHeader) ? 'Column $nextColNum' : '',
      );
      ctrl.addListener(_onTableCellEdited);
      table.cells[r].add(ctrl);
    }
    setState(() {});
    _syncMasterFromParts();
  }

  void _removeTableColumn(_RichEditorTableBlock table) {
    if (widget.readOnly || table.colCount <= 1) return;
    for (final row in table.cells) {
      final removed = row.removeLast();
      removed.dispose();
    }
    setState(() {});
    _syncMasterFromParts();
  }

  void _deleteVisualTable(int index) {
    if (widget.readOnly || index < 0 || index >= _tables.length) return;
    final removed = _tables.removeAt(index);
    removed.dispose();
    setState(() {});
    _syncMasterFromParts();
  }

  void _showInsertCustomTableDialog() {
    if (widget.readOnly) return;
    int rows = 3;
    int cols = 4;
    bool includeHeader = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.table_chart_rounded, color: Color(0xFF1E3A8A), size: 20),
                SizedBox(width: 8),
                Text('Insert Interactive Table', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SizedBox(
              width: 390,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Configure visual table dimensions for structured scholarly evaluation or amendment matrices:',
                    style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Columns', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                                  onPressed: cols > 1 ? () => setModalState(() => cols--) : null,
                                ),
                                Text('$cols', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline, size: 20),
                                  onPressed: cols < 8 ? () => setModalState(() => cols++) : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Data Rows', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                                  onPressed: rows > 1 ? () => setModalState(() => rows--) : null,
                                ),
                                Text('$rows', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline, size: 20),
                                  onPressed: rows < 15 ? () => setModalState(() => rows++) : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: includeHeader,
                    onChanged: (v) => setModalState(() => includeHeader = v ?? true),
                    title: const Text('Include shaded header row', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _insertVisualTable(
                    dataRows: rows,
                    cols: cols,
                    withHeader: includeHeader,
                  );
                },
                icon: const Icon(Icons.grid_on_rounded, size: 16),
                label: Text(
                  'Insert $cols × $rows Table',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEquationGalleryDialog() {
    if (widget.readOnly) return;
    final customEqController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          const quickTemplates = [
            ('Fraction a/b', '(a) ÷ (b)'),
            ('Power xⁿ', 'xⁿ'),
            ('Subscript xᵢ', 'xᵢ'),
            ('Square Root √', '√(x)'),
            ('Summation ∑', '∑_{i=1}^{n} (xᵢ)'),
            ('Integral ∫', '∫_{a}^{b} f(x) dx'),
            ('Limit lim', 'lim_{x→0} f(x)'),
            ('Mean / SD', 'x̄ ± SD'),
          ];

          return AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('π', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E3A8A))),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Academic Equation & Formula Gallery', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F2A4A))),
                      Text('Select a built-in equation or compose a custom mathematical expression', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            content: SizedBox(
              width: 540,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Built-In Equations (Click card to insert):',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1E3A8A)),
                    ),
                    const SizedBox(height: 8),
                    ..._builtInEquations.map((eq) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () {
                            Navigator.pop(ctx);
                            _insertSymbol(' ${eq.insertText} ');
                          },
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFCBD5E1)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      eq.title,
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                                    ),
                                    Text(
                                      eq.category,
                                      style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  eq.previewFormula,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontFamily: 'serif',
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    const Divider(height: 24),
                    const Text(
                      'π Insert New Custom Equation:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F2A4A)),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: quickTemplates.map((tpl) {
                        return ActionChip(
                          label: Text(tpl.$1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                          backgroundColor: const Color(0xFFF1F5F9),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            final t = customEqController.text;
                            customEqController.text = t.isEmpty ? tpl.$2 : '$t ${tpl.$2}';
                            setModalState(() {});
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: ['+', '−', '×', '÷', '=', '≠', '±', '≤', '≥', '≈', '√', '∑', '∫', 'π', '²', '³', 'α', 'β', 'σ', 'μ', 'χ²', 'R²'].map((op) {
                        return InkWell(
                          onTap: () {
                            customEqController.text = '${customEqController.text}$op';
                            setModalState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: Text(op, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: customEqController,
                      onChanged: (_) => setModalState(() {}),
                      style: const TextStyle(fontFamily: 'serif', fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Compose custom equation here (e.g. Y = β₀ + β₁X₁ + ε)...',
                        hintStyle: const TextStyle(fontSize: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
              ElevatedButton.icon(
                onPressed: customEqController.text.trim().isEmpty
                    ? null
                    : () {
                        final eq = customEqController.text.trim();
                        Navigator.pop(ctx);
                        _insertSymbol(' $eq ');
                      },
                icon: const Icon(Icons.functions_rounded, size: 16),
                label: const Text('Insert Custom Equation'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F2A4A),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _addSampleAttachment() {
    if (widget.readOnly) return;
    setState(() {
      _attachedFiles.add('Annotated_Evidence_Doc_${_attachedFiles.length + 1}.pdf (1.4 MB)');
    });
    widget.onAttachmentsChanged?.call(_attachedFiles);
  }

  void _removeAttachment(int index) {
    if (widget.readOnly) return;
    setState(() {
      _attachedFiles.removeAt(index);
    });
    widget.onAttachmentsChanged?.call(_attachedFiles);
  }

  Widget _buildVisualTableWidget(int tableIndex, _RichEditorTableBlock table) {
    final cols = table.colCount;
    if (cols == 0) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF94A3B8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Compact Visual Table Controls Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
              border: Border(bottom: BorderSide(color: Color(0xFFCBD5E1))),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.table_chart_rounded, size: 14, color: Color(0xFF1E3A8A)),
                    const SizedBox(width: 6),
                    Text(
                      'Structured Table (${table.rowCount} × $cols)',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF0F2A4A)),
                    ),
                  ],
                ),
                if (!widget.readOnly)
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _buildMiniTableAction('+ Row', Icons.add_rounded, () => _addTableRow(table)),
                      _buildMiniTableAction('+ Col', Icons.view_column_outlined, () => _addTableColumn(table)),
                      if (table.rowCount > (table.hasHeader ? 2 : 1))
                        _buildMiniTableAction('- Row', Icons.remove_rounded, () => _removeTableRow(table)),
                      if (cols > 1)
                        _buildMiniTableAction('- Col', Icons.remove_circle_outline, () => _removeTableColumn(table)),
                      _buildMiniTableAction(
                        'Delete',
                        Icons.delete_outline_rounded,
                        () => _deleteVisualTable(tableIndex),
                        isDestructive: true,
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // Actual Visual Bordered Table Grid
          LayoutBuilder(
            builder: (context, box) {
              final minGridWidth = cols * 120.0;
              final shouldScrollH = box.hasBoundedWidth && box.maxWidth < minGridWidth;
              final tableWidget = Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: const BorderSide(color: Color(0xFFCBD5E1), width: 1),
                  verticalInside: const BorderSide(color: Color(0xFFCBD5E1), width: 1),
                ),
                columnWidths: {
                  for (int c = 0; c < cols; c++) c: const FlexColumnWidth(1),
                },
                children: [
                  for (int r = 0; r < table.cells.length; r++)
                    TableRow(
                      decoration: BoxDecoration(
                        color: (r == 0 && table.hasHeader)
                            ? const Color(0xFFF1F5F9)
                            : Colors.white,
                      ),
                      children: [
                        for (int c = 0; c < cols; c++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            child: TextField(
                              controller: table.cells[r][c],
                              readOnly: widget.readOnly,
                              maxLines: null,
                              minLines: 1,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: (r == 0 && table.hasHeader)
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: (r == 0 && table.hasHeader)
                                    ? const Color(0xFF0F2A4A)
                                    : const Color(0xFF1E293B),
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(vertical: 2),
                                hintText: (r == 0 && table.hasHeader)
                                    ? 'Header ${c + 1}'
                                    : 'Enter cell value...',
                                hintStyle: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.normal,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              );

              if (!shouldScrollH) return tableWidget;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: minGridWidth,
                  child: tableWidget,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMiniTableAction(
    String label,
    IconData icon,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    final fg = isDestructive ? const Color(0xFFDC2626) : const Color(0xFF1E3A8A);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
        decoration: BoxDecoration(
          color: isDestructive ? const Color(0xFFFEF2F2) : Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isDestructive ? const Color(0xFFFCA5A5) : const Color(0xFFCBD5E1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 2),
            Text(
              label,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Menu Bar: Edit, View, Insert, Format, Tools, Table, Help (hidden if compact)
          if (!widget.compact)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                borderRadius: BorderRadius.vertical(top: Radius.circular(7)),
                border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  _buildTopMenuPopup('Edit', [
                    ('Undo', _undo),
                    ('Redo', _redo),
                    ('Copy All Text', () => Clipboard.setData(ClipboardData(text: widget.controller.text))),
                    ('Clear Formatting', _clearFormatting),
                  ]),
                  _buildTopMenuPopup('View', [
                    (_showMathToolbar ? 'Hide Math & Symbols Palette' : 'Show Math & Symbols Palette', () => setState(() => _showMathToolbar = !_showMathToolbar)),
                  ]),
                  _buildTopMenuPopup('Insert', [
                    ('π Equation Gallery...', _showEquationGalleryDialog),
                    ('⊞ Custom Table...', _showInsertCustomTableDialog),
                    (
                      'Evaluation Matrix (4 × 3)',
                      () => _insertVisualTable(
                            dataRows: 2,
                            cols: 4,
                            customHeaders: const ['Construct / Item', 'Assessment', 'Rating', 'Justification'],
                            presetRows: const [
                              ['Dimension 1', 'Methodological Soundness', 'Compliant', 'Rigorous sampling design'],
                              ['Dimension 2', 'Theoretical Alignment', 'Compliant', 'Clear construct operationalization'],
                            ],
                          ),
                    ),
                    ('Horizontal Line', () => _insertSymbol('\n──────────────────────────────\n')),
                    ('Signature Line', () => _insertSymbol('\n____________________________________\n[Signed & Verified — Academic Evaluator]\n')),
                    ('Attach Evidence File', _addSampleAttachment),
                  ]),
                  _buildTopMenuPopup('Format', [
                    ('Bold (**text**)', () => _formatWrap('**', '**')),
                    ('Italic (*text*)', () => _formatWrap('*', '*')),
                    ('Underline', () => _formatWrap('<u>', '</u>')),
                    ('Strikethrough', () => _formatWrap('~~', '~~')),
                    ('Superscript (x²)', () => _formatWrap('<sup>', '</sup>')),
                    ('Subscript (xᵢ)', () => _formatWrap('<sub>', '</sub>')),
                    ('Blockquote (> )', () => _insertSymbol('\n> ')),
                    ('Clear Formatting', _clearFormatting),
                  ]),
                  _buildTopMenuPopup('Tools', [
                    ('Equation & Math Builder', _showEquationGalleryDialog),
                    ('Insert APA Citation Template', () => _insertSymbol('(Author, 2026, p. 1)')),
                  ]),
                  _buildTopMenuPopup('Table', [
                    ('Insert Custom Table (Rows × Cols)...', _showInsertCustomTableDialog),
                    ('Insert 2 × 2 Table', () => _insertVisualTable(dataRows: 2, cols: 2)),
                    ('Insert 3 × 3 Table', () => _insertVisualTable(dataRows: 3, cols: 3)),
                    (
                      'Insert Corrections Table (Page | Issue | Amendment)',
                      () => _insertVisualTable(
                            dataRows: 2,
                            cols: 3,
                            customHeaders: const ['Page / Section', 'Identified Issue', 'Required Amendment'],
                            presetRows: const [
                              ['Ch. 3, p. 42', 'Sampling frame justification', 'Specify stratified calculation'],
                              ['', '', ''],
                            ],
                          ),
                    ),
                    (
                      'Insert Evaluation Matrix',
                      () => _insertVisualTable(
                            dataRows: 2,
                            cols: 4,
                            customHeaders: const ['Construct / Item', 'Assessment', 'Rating', 'Justification'],
                            presetRows: const [
                              ['Dimension 1', 'Methodological Soundness', 'Compliant', 'Good'],
                              ['', '', '', ''],
                            ],
                          ),
                    ),
                  ]),
                  _buildTopMenuPopup('Help', [
                    ('Open Equation & Symbols Palette', () => setState(() => _showMathToolbar = true)),
                  ]),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      widget.label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
                    ),
                  ),
                ],
              ),
            ),

          // Main Toolbar: Rich Formatting, Visual Table Builder, Word-Style Equation Dropdown & Math Palette
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: widget.compact ? const BorderRadius.vertical(top: Radius.circular(7)) : null,
              border: const Border(bottom: BorderSide(color: Color(0xFFCBD5E1))),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildToolIcon(Icons.undo_rounded, 'Undo', _undo),
                  _buildToolIcon(Icons.redo_rounded, 'Redo', _redo),
                  _buildDivider(),
                  // Paragraph / Heading Quick Menu
                  PopupMenuButton<String>(
                    tooltip: 'Paragraph & Heading Format',
                    onSelected: (prefix) => _insertSymbol(prefix),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: '\n# ', child: Text('Heading 1', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                      PopupMenuItem(value: '\n## ', child: Text('Heading 2', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                      PopupMenuItem(value: '\n### ', child: Text('Heading 3', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                      PopupMenuItem(value: '\n> ', child: Text('Scholarly Blockquote', style: TextStyle(fontStyle: FontStyle.italic, fontSize: 12))),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Style', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                          Icon(Icons.arrow_drop_down, size: 15, color: Color(0xFF475569)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildToolIcon(Icons.format_bold_rounded, 'Bold', () => _formatWrap('**', '**')),
                  _buildToolIcon(Icons.format_italic_rounded, 'Italic', () => _formatWrap('*', '*')),
                  _buildToolIcon(Icons.format_underlined_rounded, 'Underline', () => _formatWrap('<u>', '</u>')),
                  _buildToolIcon(Icons.format_strikethrough_rounded, 'Strikethrough', () => _formatWrap('~~', '~~')),
                  _buildToolIcon(Icons.superscript_rounded, 'Superscript (x²)', () => _insertSymbol('²')),
                  _buildToolIcon(Icons.subscript_rounded, 'Subscript (xᵢ)', () => _insertSymbol('ᵢ')),
                  _buildToolIcon(Icons.format_clear_rounded, 'Clear Formatting', _clearFormatting),
                  _buildDivider(),
                  _buildToolIcon(Icons.format_align_left_rounded, 'Align Left', () => setState(() => _textAlign = TextAlign.left)),
                  _buildToolIcon(Icons.format_align_center_rounded, 'Align Center', () => setState(() => _textAlign = TextAlign.center)),
                  _buildToolIcon(Icons.format_align_right_rounded, 'Align Right', () => setState(() => _textAlign = TextAlign.right)),
                  _buildToolIcon(Icons.format_align_justify_rounded, 'Justify', () => setState(() => _textAlign = TextAlign.justify)),
                  _buildDivider(),
                  _buildToolIcon(Icons.format_list_numbered_rounded, 'Numbered List', () => _insertSymbol('\n1. ')),
                  _buildToolIcon(Icons.format_list_bulleted_rounded, 'Bulleted List', () => _insertSymbol('\n• ')),
                  _buildToolIcon(Icons.checklist_rounded, 'Action Checklist Item', () => _insertSymbol('\n☐ ')),
                  _buildToolIcon(Icons.horizontal_rule_rounded, 'Insert Section Divider', () => _insertSymbol('\n──────────────────────────────\n')),
                  _buildDivider(),

                  // Add Visual Table Dropdown Button
                  PopupMenuButton<String>(
                    tooltip: 'Add Interactive Table or Matrix',
                    onSelected: (action) {
                      if (action == 'custom') {
                        _showInsertCustomTableDialog();
                      } else if (action == '2x2') {
                        _insertVisualTable(dataRows: 2, cols: 2);
                      } else if (action == '3x3') {
                        _insertVisualTable(dataRows: 3, cols: 3);
                      } else if (action == 'matrix') {
                        _insertVisualTable(
                          dataRows: 2,
                          cols: 4,
                          customHeaders: const ['Construct / Item', 'Assessment', 'Rating', 'Justification'],
                          presetRows: const [
                            ['Dimension 1', 'Methodological Soundness', 'Compliant', 'Good'],
                            ['', '', '', ''],
                          ],
                        );
                      } else if (action == 'corrections') {
                        _insertVisualTable(
                          dataRows: 2,
                          cols: 3,
                          customHeaders: const ['Chapter / Page', 'Evaluator Observation', 'Required Candidate Action'],
                          presetRows: const [
                            ['Ch. 3, p. 45', 'Clarify sampling stratification', 'Add justification table'],
                            ['', '', ''],
                          ],
                        );
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: '2x2', child: Text('Insert 2 × 2 Visual Table', style: TextStyle(fontSize: 12))),
                      PopupMenuItem(value: '3x3', child: Text('Insert 3 × 3 Visual Table', style: TextStyle(fontSize: 12))),
                      PopupMenuItem(value: 'corrections', child: Text('Insert Corrections Matrix (Page | Issue | Action)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                      PopupMenuItem(value: 'matrix', child: Text('Insert Academic Evaluation Matrix (4 × 2)', style: TextStyle(fontSize: 12))),
                      PopupMenuDivider(),
                      PopupMenuItem(value: 'custom', child: Text('⊞ Custom Table (Rows × Columns)...', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)))),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.table_chart_outlined, size: 14, color: Color(0xFF1E3A8A)),
                          SizedBox(width: 4),
                          Text('Table', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A))),
                          Icon(Icons.arrow_drop_down, size: 15, color: Color(0xFF1E3A8A)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Word-Style π Equation Gallery Button
                  InkWell(
                    onTap: _showEquationGalleryDialog,
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF3B82F6)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('π', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, fontFamily: 'serif', color: Color(0xFF1E3A8A))),
                          SizedBox(width: 4),
                          Text('Equation', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A))),
                          Icon(Icons.arrow_drop_down, size: 15, color: Color(0xFF1E3A8A)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Mathematical Operators & Statistical Symbols Palette Toggle
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _showMathToolbar ? const Color(0xFF1E3A8A) : Colors.white,
                      foregroundColor: _showMathToolbar ? Colors.white : const Color(0xFF1E3A8A),
                      elevation: 0,
                      side: const BorderSide(color: Color(0xFF3B82F6)),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.functions_rounded, size: 14),
                    label: const Text('Formula / Math', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    onPressed: () => setState(() => _showMathToolbar = !_showMathToolbar),
                  ),
                  const SizedBox(width: 6),
                  _buildToolIcon(
                    Icons.draw_outlined,
                    'Insert Signature Line',
                    () => _insertSymbol('\n____________________________________\n[Digital Evaluator Verification]\n'),
                  ),
                  _buildToolIcon(Icons.attach_file_rounded, 'Attach Supplementary Document', _addSampleAttachment),
                ],
              ),
            ),
          ),

          // Expanded Mathematical Operators, Functions & Statistical Symbols Palette Bar (when toggled)
          if (_showMathToolbar)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFFEFF6FF),
                border: Border(bottom: BorderSide(color: Color(0xFFBFDBFE))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        const Text(
                          'Mathematical Operators, Functions & Statistical Symbols:',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF1E40AF)),
                        ),
                        const SizedBox(width: 10),
                        for (final cat in ['All', ..._categorizedMathSymbols.keys])
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: InkWell(
                              onTap: () => setState(() => _selectedMathCategory = cat),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _selectedMathCategory == cat ? const Color(0xFF1E3A8A) : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFF93C5FD)),
                                ),
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: _selectedMathCategory == cat ? Colors.white : const Color(0xFF1E3A8A),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        TextButton.icon(
                          onPressed: _showEquationGalleryDialog,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.open_in_new_rounded, size: 12, color: Color(0xFF1D4ED8)),
                          label: const Text('Built-In Equations', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF1D4ED8))),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: _activeMathSymbols.map((sym) {
                      return InkWell(
                        onTap: () => _insertSymbol(sym),
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFF93C5FD)),
                          ),
                          child: Text(
                            sym,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1E3A8A)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

          // Editor Canvas: Prose TextField + Interactive Visual Tables
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _proseController,
                  readOnly: widget.readOnly,
                  textAlign: _textAlign,
                  maxLines: null,
                  minLines: _tables.isEmpty ? widget.minLines : 2,
                  style: const TextStyle(fontSize: 13, height: 1.5, color: Color(0xFF0F172A)),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
                for (int idx = 0; idx < _tables.length; idx++)
                  _buildVisualTableWidget(idx, _tables[idx]),
              ],
            ),
          ),

          // Live Word Count & Autosave Status Footer
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$_wordCount words',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '• ${widget.controller.text.length} characters${_tables.isNotEmpty ? " • ${_tables.length} table${_tables.length > 1 ? "s" : ""}" : ""}',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (widget.autosaveStatus != null && widget.autosaveStatus!.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_done_outlined, size: 13, color: Color(0xFF059669)),
                          const SizedBox(width: 4),
                          Text(
                            widget.autosaveStatus!,
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF059669)),
                          ),
                        ],
                      ),
                    const Text(
                      'ORBIT Academic Rich Editor',
                      style: TextStyle(fontSize: 10.5, fontStyle: FontStyle.italic, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Files & Attachments Section
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(7)),
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.compact) ...[
                  Row(
                    children: [
                      Checkbox(
                        value: _discussionSubscription,
                        onChanged: widget.readOnly ? null : (v) => setState(() => _discussionSubscription = v ?? true),
                        visualDensity: VisualDensity.compact,
                      ),
                      const Flexible(
                        child: Text(
                          'Discussion / Manuscript subscription',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFF64748B)),
                    ],
                  ),
                  const SizedBox(height: 6),
                ],
                const Row(
                  children: [
                    Icon(Icons.folder_open_rounded, size: 16, color: Color(0xFF1E3A8A)),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Files & Attached Evidence',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Drag and drop dropzone container
                InkWell(
                  onTap: widget.readOnly ? null : _addSampleAttachment,
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: widget.compact ? 10 : 16, horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF93C5FD),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.cloud_upload_outlined, size: 26, color: Color(0xFF2563EB)),
                        const SizedBox(height: 4),
                        const Text(
                          'You can drag and drop files here to add them (or click to browse)',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF2563EB)),
                        ),
                        if (!widget.compact) ...[
                          const SizedBox(height: 2),
                          const Text(
                            'Maximum file size: 10 MB, maximum number of files: 9 (PDF, DOCX, XLSX)',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Attached Files Chips List
                if (_attachedFiles.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _attachedFiles.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final fileName = entry.value;
                      return Chip(
                        backgroundColor: const Color(0xFFEFF6FF),
                        side: const BorderSide(color: Color(0xFFBFDBFE)),
                        avatar: const Icon(Icons.picture_as_pdf_rounded, size: 16, color: Color(0xFFDC2626)),
                        label: Text(fileName, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A))),
                        deleteIcon: const Icon(Icons.close_rounded, size: 14, color: Color(0xFFDC2626)),
                        onDeleted: widget.readOnly ? null : () => _removeAttachment(idx),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMenuPopup(String title, List<(String, VoidCallback)> items) {
    return PopupMenuButton<int>(
      tooltip: title,
      padding: EdgeInsets.zero,
      onSelected: (index) => items[index].$2(),
      itemBuilder: (_) => [
        for (int i = 0; i < items.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: 36,
            child: Text(items[i].$1, style: const TextStyle(fontSize: 12)),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: Text(
          title,
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155), fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildToolIcon(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: widget.readOnly ? null : onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(icon, size: 16, color: const Color(0xFF334155)),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 16,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      color: const Color(0xFFCBD5E1),
    );
  }
}
