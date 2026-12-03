import 'dart:ui_web' as ui_web;
import 'dart:html' as html;
import 'package:flutter/widgets.dart';

void main() {
  ui_web.platformViewRegistry.registerViewFactory(
    'test-pdf-view',
    (int viewId) => html.IFrameElement()..src = 'about:blank',
  );
  print('Registered successfully');
}
