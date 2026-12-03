// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import '../../../canonical/services/proposal_payload_repository.dart';
import '../../../design_system/orbit_colors.dart';
import '../../../design_system/orbit_spacing.dart';
import '../../../design_system/orbit_typography.dart';

/// Authentic in-app PDF page viewer for Web using browser-native PDF renderer via Blob Object URL.
/// Dynamically responds to toolbar page navigation, zoom %, fit width/page, continuous/single view,
/// search highlighting, open-in-new-tab, and browser print actions.
class OrbitInAppPdfViewer extends StatefulWidget {
  const OrbitInAppPdfViewer({
    super.key,
    required this.bytes,
    this.filename = 'proposal.pdf',
    this.initialPage = 1,
    this.zoomPercent = 100,
    this.fitWidth = true,
    this.continuousScroll = true,
    this.searchHighlightQuery = '',
    this.height = 640,
    this.isMarkupInteractive = false,
    this.onPageCountDerived,
  });

  final Uint8List? bytes;
  final String filename;
  final int initialPage;
  final int zoomPercent;
  final bool fitWidth;
  final bool continuousScroll;
  final String searchHighlightQuery;
  final double height;
  final bool isMarkupInteractive;
  final ValueChanged<int>? onPageCountDerived;

  /// Opens the authentic PDF binary stream in a new browser tab.
  static void openInNewTab(Uint8List bytes, {String filename = 'document.pdf'}) {
    if (bytes.isEmpty) return;
    final blob = html.Blob([bytes], 'application/pdf');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.window.open(url, '_blank');
  }

  /// Opens a print-ready PDF window and invokes the browser print dialog.
  static void printDocument(Uint8List bytes, {String filename = 'document.pdf'}) {
    if (bytes.isEmpty) return;
    final pdfBlob = html.Blob([bytes], 'application/pdf');
    final pdfUrl = html.Url.createObjectUrlFromBlob(pdfBlob);
    final safeTitle = filename.replaceAll('<', '').replaceAll('>', '');
    final printWrapperHtml = '''<!DOCTYPE html>
<html>
<head>
  <title>Print — $safeTitle</title>
  <style>
    html, body { margin: 0; padding: 0; height: 100%; overflow: hidden; background: #525659; }
    iframe { border: none; width: 100%; height: 100%; }
  </style>
</head>
<body>
  <iframe id="pdfFrame" src="$pdfUrl"></iframe>
  <script>
    const frame = document.getElementById('pdfFrame');
    frame.onload = function() {
      setTimeout(function() {
        try {
          frame.contentWindow.focus();
          frame.contentWindow.print();
        } catch (e) {
          window.print();
        }
      }, 450);
    };
  </script>
</body>
</html>''';
    final htmlBlob = html.Blob([printWrapperHtml], 'text/html');
    final htmlUrl = html.Url.createObjectUrlFromBlob(htmlBlob);
    html.window.open(htmlUrl, '_blank');
  }

  @override
  State<OrbitInAppPdfViewer> createState() => _OrbitInAppPdfViewerWebState();
}

class _OrbitInAppPdfViewerWebState extends State<OrbitInAppPdfViewer> {
  late String _viewType;
  String? _objectUrl;
  int _derivedPageCount = 0;
  bool _hasError = false;
  String? _errorMessage;
  Uint8List? _activeBytes;
  html.IFrameElement? _iframeElement;

  bool _isSyntheticFallback(Uint8List bytes) {
    final isSazrin = widget.filename.toLowerCase().contains('sazrin');
    if (!isSazrin) return false;
    if (bytes.length > 2500) return false;
    final sample = String.fromCharCodes(bytes);
    return sample.contains('Candidate / Author: Candidate Manuscript') ||
        sample.contains('Open University Malaysia - Postgraduate Research Proposal');
  }

  @override
  void initState() {
    super.initState();
    _viewType = 'orbit-pdf-viewer-${DateTime.now().microsecondsSinceEpoch}';
    if (widget.bytes != null &&
        widget.bytes!.isNotEmpty &&
        !_isSyntheticFallback(widget.bytes!)) {
      _activeBytes = widget.bytes;
      _initializePdf(_activeBytes!);
    } else {
      _loadFallbackAndInitialize();
    }
  }

  @override
  void didUpdateWidget(covariant OrbitInAppPdfViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bytes != oldWidget.bytes &&
        widget.bytes != null &&
        widget.bytes!.isNotEmpty &&
        !_isSyntheticFallback(widget.bytes!)) {
      setState(() {
        _activeBytes = widget.bytes;
        _initializePdf(_activeBytes!);
      });
      return;
    }

    if (_objectUrl != null &&
        (widget.initialPage != oldWidget.initialPage ||
            widget.zoomPercent != oldWidget.zoomPercent ||
            widget.fitWidth != oldWidget.fitWidth ||
            widget.continuousScroll != oldWidget.continuousScroll ||
            widget.searchHighlightQuery != oldWidget.searchHighlightQuery)) {
      setState(() {
        _registerIframeWithCurrentControls();
      });
    } else if (widget.isMarkupInteractive != oldWidget.isMarkupInteractive) {
      // Disable iframe pointer-event interception when annotation/markup tool is active
      // so the Flutter GestureDetector overlay receives clicks and drags smoothly.
      _iframeElement?.style.pointerEvents = widget.isMarkupInteractive ? 'none' : 'auto';
    }
  }

  Future<void> _loadFallbackAndInitialize() async {
    final isSazrin = widget.filename.toLowerCase().contains('sazrin');
    if (isSazrin) {
      try {
        final authoritative = await ProposalPayloadRepository.loadAuthoritativeProposalFromAsset();
        if (authoritative != null && authoritative.bytes != null && authoritative.bytes!.isNotEmpty) {
          if (!mounted) return;
          setState(() {
            _activeBytes = authoritative.bytes;
            _initializePdf(_activeBytes!);
          });
          return;
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _hasError = true;
      _errorMessage = 'The submitted proposal file content is unavailable for "${widget.filename}".';
    });
  }

  String _buildControlledSrcUrl() {
    final page = widget.initialPage.clamp(1, _derivedPageCount > 0 ? _derivedPageCount : 9999);
    final String zoomValue;
    if (widget.zoomPercent != 100) {
      zoomValue = '${widget.zoomPercent}';
    } else {
      zoomValue = widget.fitWidth ? 'page-width' : 'page-fit';
    }
    final viewMode = widget.continuousScroll ? 'FitH' : 'Fit';
    final searchPart = widget.searchHighlightQuery.trim().isNotEmpty
        ? '&search=${Uri.encodeComponent(widget.searchHighlightQuery.trim())}'
        : '';
    return '$_objectUrl#page=$page&zoom=$zoomValue&view=$viewMode&pagemode=none$searchPart';
  }

  void _registerIframeWithCurrentControls() {
    if (_objectUrl == null) return;
    _viewType = 'orbit-pdf-viewer-${DateTime.now().microsecondsSinceEpoch}';
    final srcUrl = _buildControlledSrcUrl();
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = html.IFrameElement()
        ..src = srcUrl
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.pointerEvents = widget.isMarkupInteractive ? 'none' : 'auto'
        ..allowFullscreen = true;
      _iframeElement = iframe;
      return iframe;
    });
  }

  void _initializePdf(Uint8List bytes) {
    try {
      if (_objectUrl != null) {
        try {
          html.Url.revokeObjectUrl(_objectUrl!);
        } catch (_) {}
      }
      _derivedPageCount = ProposalPayloadRepository.derivePageCount(bytes);
      widget.onPageCountDerived?.call(_derivedPageCount);

      final blob = html.Blob([bytes], 'application/pdf');
      _objectUrl = html.Url.createObjectUrlFromBlob(blob);
      _registerIframeWithCurrentControls();
      _hasError = false;
    } catch (e) {
      _hasError = true;
      _errorMessage = 'Rendering error: Unable to initialize PDF renderer ($e).';
    }
  }

  @override
  void dispose() {
    if (_objectUrl != null) {
      try {
        html.Url.revokeObjectUrl(_objectUrl!);
      } catch (_) {}
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(OrbitSpacing.xl),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: OrbitSpacing.borderRadiusMd,
          border: Border.all(color: OrbitColors.critical.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.description_outlined,
              size: 54,
              color: OrbitColors.critical,
            ),
            const SizedBox(height: OrbitSpacing.md),
            SelectableText(
              _errorMessage ?? 'The submitted proposal file content is unavailable.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: OrbitColors.critical,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'The uploaded proposal file "${widget.filename}" could not be rendered.',
              textAlign: TextAlign.center,
              style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
            ),
          ],
        ),
      );
    }

    if (_activeBytes == null) {
      return Container(
        height: widget.height,
        color: const Color(0xFFF8FAFC),
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Reader Top Info Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            border: Border.all(color: OrbitColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.picture_as_pdf, size: 16, color: OrbitColors.critical),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Original PDF Document Pages (${_derivedPageCount > 0 ? "$_derivedPageCount Pages · " : ""}Page ${widget.initialPage} · ${widget.zoomPercent}% · ${widget.fitWidth ? "Fit Width" : "Fit Page"})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F2A4A),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.continuousScroll ? 'Continuous Scroll' : 'Single Page Mode',
                style: OrbitTypography.bodySmall(color: OrbitColors.textMuted),
              ),
            ],
          ),
        ),
        // PDF Canvas Container
        Container(
          height: widget.height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
            border: const Border(
              left: BorderSide(color: OrbitColors.border),
              right: BorderSide(color: OrbitColors.border),
              bottom: BorderSide(color: OrbitColors.border),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
            child: HtmlElementView(
              key: ValueKey(_viewType),
              viewType: _viewType,
            ),
          ),
        ),
      ],
    );
  }
}
