import 'dart:convert';
import 'package:flutter/material.dart';
import '../../canonical/models/assessor_appointment_models.dart';
import '../services/shared_storage/shared_storage.dart';

/// Visual canvas stroke/mark drawn directly over the PDF manuscript viewer.
class OrbitPdfVisualMark {
  OrbitPdfVisualMark({
    required this.id,
    required this.pageNumber,
    required this.tool,
    required this.colorHex,
    required this.points,
    this.note = '',
    required this.authorName,
    required this.createdAt,
  });

  final String id;
  final int pageNumber;
  final AnnotationType tool;
  final String colorHex;
  final List<Offset> points; // Normalized 0.0..1.0 coordinates relative to viewer box
  String note;
  final String authorName;
  final DateTime createdAt;

  Color get color {
    final clean = colorHex.replaceAll('#', '');
    final val = int.tryParse(clean, radix: 16) ?? 0xFACC15;
    return Color(0xFF000000 | val);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'pageNumber': pageNumber,
        'tool': tool.name,
        'colorHex': colorHex,
        'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
        'note': note,
        'authorName': authorName,
        'createdAt': createdAt.toIso8601String(),
      };

  factory OrbitPdfVisualMark.fromJson(Map<String, dynamic> json) {
    final toolName = json['tool'] as String? ?? 'highlight';
    final tool = AnnotationType.values.firstWhere(
      (t) => t.name == toolName,
      orElse: () => AnnotationType.highlight,
    );
    final rawPts = (json['points'] as List<dynamic>? ?? const []);
    final pts = rawPts.map((e) {
      final m = e as Map<String, dynamic>;
      return Offset((m['x'] as num).toDouble(), (m['y'] as num).toDouble());
    }).toList();
    return OrbitPdfVisualMark(
      id: json['id'] as String? ?? 'MK-0',
      pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 1,
      tool: tool,
      colorHex: json['colorHex'] as String? ?? '#FACC15',
      points: pts,
      note: json['note'] as String? ?? '',
      authorName: json['authorName'] as String? ?? 'Evaluator',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// Interactive Highlighter, Marker, Underline, Strikethrough, Sticky Pin & Callout
/// Canvas Overlay wrapping any PDF or Manuscript viewer.
class OrbitPdfAnnotationOverlay extends StatefulWidget {
  const OrbitPdfAnnotationOverlay({
    super.key,
    required this.child,
    required this.storageScopeKey,
    required this.currentPage,
    required this.activeTool,
    required this.isMarkupInteractive,
    required this.activeColorHex,
    required this.authorName,
    this.onToggleScrollMode,
    this.onMarkAdded,
    this.onAnnotationsChanged,
  });

  final Widget child;
  final String storageScopeKey;
  final int currentPage;
  final AnnotationType activeTool;
  final bool isMarkupInteractive;
  final String activeColorHex;
  final String authorName;
  final VoidCallback? onToggleScrollMode;
  final void Function(AnnotationType tool, String note, int page)? onMarkAdded;
  final VoidCallback? onAnnotationsChanged;

  static List<OrbitPdfVisualMark> loadMarks(String scopeKey) {
    try {
      final raw = SharedStorageService.getString('orbit_pdf_visual_marks_$scopeKey');
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => OrbitPdfVisualMark.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static void saveMarks(String scopeKey, List<OrbitPdfVisualMark> marks) {
    try {
      final encoded = jsonEncode(marks.map((m) => m.toJson()).toList());
      SharedStorageService.setString('orbit_pdf_visual_marks_$scopeKey', encoded);
    } catch (_) {}
  }

  static void clearMarks(String scopeKey) {
    SharedStorageService.remove('orbit_pdf_visual_marks_$scopeKey');
  }

  @override
  State<OrbitPdfAnnotationOverlay> createState() => OrbitPdfAnnotationOverlayState();
}

class OrbitPdfAnnotationOverlayState extends State<OrbitPdfAnnotationOverlay> {
  List<OrbitPdfVisualMark> _marks = [];
  List<Offset>? _inProgressPoints;

  @override
  void initState() {
    super.initState();
    _marks = OrbitPdfAnnotationOverlay.loadMarks(widget.storageScopeKey);
  }

  @override
  void didUpdateWidget(covariant OrbitPdfAnnotationOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storageScopeKey != widget.storageScopeKey) {
      setState(() {
        _marks = OrbitPdfAnnotationOverlay.loadMarks(widget.storageScopeKey);
      });
    }
  }

  void saveNow() {
    OrbitPdfAnnotationOverlay.saveMarks(widget.storageScopeKey, _marks);
    widget.onAnnotationsChanged?.call();
  }

  void undoLastMark() {
    if (_marks.isEmpty) return;
    setState(() {
      _marks.removeLast();
      OrbitPdfAnnotationOverlay.saveMarks(widget.storageScopeKey, _marks);
    });
    widget.onAnnotationsChanged?.call();
  }

  void clearAllMarks() {
    setState(() {
      _marks.clear();
      OrbitPdfAnnotationOverlay.clearMarks(widget.storageScopeKey);
    });
    widget.onAnnotationsChanged?.call();
  }

  void _promptPinComment(Offset normalizedPos) {
    final ctrl = TextEditingController();
    final isSticky = widget.activeTool == AnnotationType.stickyComment;

    showDialog(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(widget.activeTool.icon, color: const Color(0xFF0F2A4A), size: 20),
            const SizedBox(width: 8),
            Text(
              isSticky ? 'Add Sticky Note Pin (Page ${widget.currentPage})' : 'Add Text Callout Remark (Page ${widget.currentPage})',
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: ctrl,
            autofocus: true,
            maxLines: 3,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Enter correction remark or scholarly observation for candidate...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
              contentPadding: const EdgeInsets.all(10),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              final text = ctrl.text.trim();
              Navigator.pop(ctx);
              if (text.isEmpty) return;
              final mark = OrbitPdfVisualMark(
                id: 'VM-${DateTime.now().microsecondsSinceEpoch}',
                pageNumber: widget.currentPage,
                tool: widget.activeTool,
                colorHex: widget.activeColorHex,
                points: [normalizedPos],
                note: text,
                authorName: widget.authorName,
                createdAt: DateTime.now(),
              );
              setState(() {
                _marks.add(mark);
                OrbitPdfAnnotationOverlay.saveMarks(widget.storageScopeKey, _marks);
              });
              widget.onMarkAdded?.call(widget.activeTool, text, widget.currentPage);
              widget.onAnnotationsChanged?.call();
            },
            icon: const Icon(Icons.check, size: 16),
            label: const Text('Save Annotation'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F2A4A),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _inspectExistingPin(OrbitPdfVisualMark mark) {
    final editCtrl = TextEditingController(text: mark.note);
    showDialog(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(mark.tool.icon, color: const Color(0xFF0F2A4A), size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${mark.tool.label} · Page ${mark.pageNumber}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('By ${mark.authorName}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              const SizedBox(height: 8),
              TextField(
                controller: editCtrl,
                maxLines: 3,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  contentPadding: const EdgeInsets.all(10),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _marks.removeWhere((m) => m.id == mark.id);
                OrbitPdfAnnotationOverlay.saveMarks(widget.storageScopeKey, _marks);
              });
              widget.onAnnotationsChanged?.call();
            },
            icon: const Icon(Icons.delete_outline, size: 16, color: Color(0xFFDC2626)),
            label: const Text('Delete', style: TextStyle(color: Color(0xFFDC2626))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                mark.note = editCtrl.text.trim();
                OrbitPdfAnnotationOverlay.saveMarks(widget.storageScopeKey, _marks);
              });
              widget.onAnnotationsChanged?.call();
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F2A4A), foregroundColor: Colors.white),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pageMarks = _marks.where((m) => m.pageNumber == widget.currentPage).toList();
    final isPinTool = widget.activeTool == AnnotationType.stickyComment ||
        widget.activeTool == AnnotationType.textComment;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth > 0 ? constraints.maxWidth : 600.0;
        final height = constraints.maxHeight > 0 ? constraints.maxHeight : 600.0;

        Offset normalize(Offset local) => Offset(
              (local.dx / width).clamp(0.02, 0.98),
              (local.dy / height).clamp(0.02, 0.98),
            );

        void addSingleClickSpan(Offset normalizedPos) {
          final startX = (normalizedPos.dx - 0.12).clamp(0.03, 0.80);
          final endX = (startX + 0.24).clamp(0.15, 0.97);
          final mark = OrbitPdfVisualMark(
            id: 'VM-${DateTime.now().microsecondsSinceEpoch}',
            pageNumber: widget.currentPage,
            tool: widget.activeTool,
            colorHex: widget.activeColorHex,
            points: [Offset(startX, normalizedPos.dy), Offset(endX, normalizedPos.dy)],
            note: '${widget.activeTool.label} markup on Page ${widget.currentPage}',
            authorName: widget.authorName,
            createdAt: DateTime.now(),
          );
          setState(() {
            _marks.add(mark);
            _inProgressPoints = null;
            OrbitPdfAnnotationOverlay.saveMarks(widget.storageScopeKey, _marks);
          });
          widget.onMarkAdded?.call(
            widget.activeTool,
            '${widget.activeTool.label} mark applied on Page ${widget.currentPage}',
            widget.currentPage,
          );
          widget.onAnnotationsChanged?.call();
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            // Underlying PDF Viewer
            widget.child,

            // Visual Paint Layer for Highlights, Underlines, Strikethroughs & Freehand Marker
            IgnorePointer(
              ignoring: !widget.isMarkupInteractive,
              child: MouseRegion(
                cursor: widget.isMarkupInteractive
                    ? (isPinTool ? SystemMouseCursors.click : SystemMouseCursors.precise)
                    : SystemMouseCursors.basic,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapUp: isPinTool
                      ? (details) => _promptPinComment(normalize(details.localPosition))
                      : (details) => addSingleClickSpan(normalize(details.localPosition)),
                  onPanStart: isPinTool
                      ? null
                      : (details) {
                          setState(() {
                            _inProgressPoints = [normalize(details.localPosition)];
                          });
                        },
                  onPanUpdate: isPinTool
                      ? null
                      : (details) {
                          if (_inProgressPoints == null) return;
                          setState(() {
                            _inProgressPoints!.add(normalize(details.localPosition));
                          });
                        },
                  onPanEnd: isPinTool
                      ? null
                      : (_) {
                          final pts = _inProgressPoints;
                          if (pts == null || pts.isEmpty) {
                            setState(() => _inProgressPoints = null);
                            return;
                          }
                          final effectivePts = pts.length < 2
                              ? [
                                  Offset((pts.first.dx - 0.12).clamp(0.03, 0.80), pts.first.dy),
                                  Offset(((pts.first.dx - 0.12).clamp(0.03, 0.80) + 0.24).clamp(0.15, 0.97), pts.first.dy),
                                ]
                              : List<Offset>.from(pts);
                          final mark = OrbitPdfVisualMark(
                            id: 'VM-${DateTime.now().microsecondsSinceEpoch}',
                            pageNumber: widget.currentPage,
                            tool: widget.activeTool,
                            colorHex: widget.activeColorHex,
                            points: effectivePts,
                            note: '${widget.activeTool.label} markup on Page ${widget.currentPage}',
                            authorName: widget.authorName,
                            createdAt: DateTime.now(),
                          );
                          setState(() {
                            _marks.add(mark);
                            _inProgressPoints = null;
                            OrbitPdfAnnotationOverlay.saveMarks(widget.storageScopeKey, _marks);
                          });
                          widget.onMarkAdded?.call(
                            widget.activeTool,
                            '${widget.activeTool.label} mark applied on Page ${widget.currentPage}',
                            widget.currentPage,
                          );
                          widget.onAnnotationsChanged?.call();
                        },
                  child: CustomPaint(
                    painter: _PdfMarkupPainter(
                      marks: pageMarks,
                      inProgressPoints: _inProgressPoints,
                      inProgressTool: widget.activeTool,
                      inProgressColorHex: widget.activeColorHex,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),

            // Interactive Sticky Note & Text Callout Pins
            ...pageMarks
                .where((m) =>
                    (m.tool == AnnotationType.stickyComment || m.tool == AnnotationType.textComment) &&
                    m.points.isNotEmpty)
                .map((pin) {
              final pos = pin.points.first;
              final isCallout = pin.tool == AnnotationType.textComment;
              return Positioned(
                left: (pos.dx * width - 14).clamp(4.0, width - 180),
                top: (pos.dy * height - 14).clamp(4.0, height - 48),
                child: GestureDetector(
                  onTap: () => _inspectExistingPin(pin),
                  child: Material(
                    color: Colors.transparent,
                    elevation: 3,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      constraints: BoxConstraints(maxWidth: isCallout ? 190 : 150),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isCallout ? Colors.white : const Color(0xFFFEF08A),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isCallout ? const Color(0xFFDC2626) : const Color(0xFFEAB308),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            pin.tool.icon,
                            size: 13,
                            color: isCallout ? const Color(0xFFDC2626) : const Color(0xFF854D0E),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              pin.note,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: isCallout ? const Color(0xFF991B1B) : const Color(0xFF713F12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

            // Active Markup Floating Indicator Banner (top-right inside viewer)
            if (widget.isMarkupInteractive)
              Positioned(
                top: 40,
                right: 12,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F2A4A).withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.activeTool.icon, size: 14, color: const Color(0xFFFACC15)),
                        const SizedBox(width: 6),
                        Text(
                          isPinTool
                              ? '${widget.activeTool.label}: Click anywhere to place note'
                              : '${widget.activeTool.label}: Drag across text to mark',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        if (widget.onToggleScrollMode != null) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: widget.onToggleScrollMode,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'Scroll PDF',
                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PdfMarkupPainter extends CustomPainter {
  _PdfMarkupPainter({
    required this.marks,
    this.inProgressPoints,
    required this.inProgressTool,
    required this.inProgressColorHex,
  });

  final List<OrbitPdfVisualMark> marks;
  final List<Offset>? inProgressPoints;
  final AnnotationType inProgressTool;
  final String inProgressColorHex;

  void _paintStroke(Canvas canvas, Size size, List<Offset> normPoints, AnnotationType tool, Color baseColor) {
    if (normPoints.length < 2) return;
    final pts = normPoints.map((p) => Offset(p.dx * size.width, p.dy * size.height)).toList();

    if (tool == AnnotationType.highlight) {
      final paint = Paint()
        ..color = baseColor.withValues(alpha: 0.36)
        ..strokeWidth = 18.0
        ..strokeCap = StrokeCap.square
        ..style = PaintingStyle.stroke;
      final start = pts.first;
      final end = pts.last;
      // Snap near-horizontal drags into clean straight highlight bands
      if ((end.dy - start.dy).abs() < 24) {
        canvas.drawLine(start, Offset(end.dx, start.dy), paint);
      } else {
        final path = Path()..moveTo(pts.first.dx, pts.first.dy);
        for (int i = 1; i < pts.length; i++) {
          path.lineTo(pts[i].dx, pts[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    } else if (tool == AnnotationType.underline) {
      final paint = Paint()
        ..color = baseColor.withValues(alpha: 0.9)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(pts.first, Offset(pts.last.dx, pts.first.dy), paint);
    } else if (tool == AnnotationType.strikethrough) {
      final paint = Paint()
        ..color = const Color(0xFFDC2626).withValues(alpha: 0.88)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(pts.first, Offset(pts.last.dx, pts.first.dy), paint);
    } else if (tool == AnnotationType.freehandMarker) {
      final paint = Paint()
        ..color = baseColor.withValues(alpha: 0.85)
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final m in marks) {
      if (m.tool == AnnotationType.stickyComment || m.tool == AnnotationType.textComment) continue;
      _paintStroke(canvas, size, m.points, m.tool, m.color);
    }
    if (inProgressPoints != null && inProgressPoints!.length >= 2) {
      final clean = inProgressColorHex.replaceAll('#', '');
      final val = int.tryParse(clean, radix: 16) ?? 0xFACC15;
      _paintStroke(canvas, size, inProgressPoints!, inProgressTool, Color(0xFF000000 | val));
    }
  }

  @override
  bool shouldRepaint(covariant _PdfMarkupPainter oldDelegate) => true;
}
