import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'platform/native_stub.dart'
    if (dart.library.io) 'platform/native_io.dart'
    if (dart.library.js_interop) 'platform/native_web.dart' as native;
import 'theme.dart';
import 'widgets.dart';

// =====================================================================
// 📤 تصدير البطاقات والصفحات: صورة PNG أو ملف PDF
// نلتقط الواجهة نفسها صورةً، فيظهر الخط العربي واتجاهه كما في التطبيق تمامًا.
// =====================================================================

/// يلتقط ما داخل RepaintBoundary صورةً بدقة عالية
Future<Uint8List?> capture(GlobalKey key, {double ratio = 2.5}) async {
  final b = key.currentContext?.findRenderObject();
  if (b is! RenderRepaintBoundary) return null;
  final img = await b.toImage(pixelRatio: ratio);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  return data?.buffer.asUint8List();
}

/// يحفظ صورة البطاقة أو يشاركها
Future<void> exportPng(BuildContext context, GlobalKey key, String name) async {
  final png = await capture(key);
  if (png == null) {
    if (context.mounted) snack(context, 'تعذّر تجهيز الصورة');
    return;
  }
  final msg = await native.saveOrShare(png, '$name.png', 'image/png');
  if (msg != null && context.mounted) snack(context, msg);
}

/// يبني ملف PDF من عدة صفحات (كل صفحة RepaintBoundary بمقاس A4) ويحفظه أو يشاركه
Future<void> exportPdf(BuildContext context, List<GlobalKey> pages, String name, {bool landscape = false}) async {
  final doc = pw.Document(title: name, author: 'Mada');
  for (final k in pages) {
    final png = await capture(k, ratio: 2.2);
    if (png == null) continue;
    final img = pw.MemoryImage(png);
    doc.addPage(pw.Page(
      pageFormat: landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Image(img, fit: pw.BoxFit.contain),
    ));
  }
  final bytes = await doc.save();
  final msg = await native.saveOrShare(Uint8List.fromList(bytes), '$name.pdf', 'application/pdf');
  if (msg != null && context.mounted) snack(context, msg);
}

/// صفحة بمقاس A4 (595×842) جاهزة للتصدير
class A4Page extends StatelessWidget {
  final GlobalKey boundary;
  final Widget child;
  const A4Page({super.key, required this.boundary, required this.child});
  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 18, offset: Offset(0, 6))]),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 595),
            child: KeepColors(child: FittedBox(
            child: RepaintBoundary(
              key: boundary,
              child: Container(
                width: 595,
                height: 842,
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(40, 36, 40, 30),
                child: Directionality(textDirection: TextDirection.rtl, child: child),
              ),
            ),
          )),
          ),
        ),
      );
}
