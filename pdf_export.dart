import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;

import '../theme.dart';
import 'doc_model.dart';
import 'text_util.dart';

/// A4 পেজ (পয়েন্টে) ও রেন্ডার স্কেল।
///
/// বাংলা যুক্তাক্ষর ও আরবি জোড়া-অক্ষর ঠিকভাবে দেখানোর জন্য টেক্সট Flutter-এর
/// নিজস্ব টেক্সট ইঞ্জিন (HarfBuzz) দিয়ে আঁকা হয়, তারপর প্রতিটি পেজ
/// A4 PDF-এ হাই-রেজোলিউশন ছবি হিসেবে বসানো হয়।
const double kPageW = 595.28;
const double kPageH = 841.89;
const double kRasterScale = 2.6;
const double _mx = 42;
const double _mTop = 36;
const double _mBottom = 54;

class _Seg {
  final String text;
  final bool arabic;
  const _Seg(this.text, this.arabic);
}

TextStyle _ts(bool arabic, bool bold, double k, Color color) => TextStyle(
      fontFamily: arabic ? 'TraditionalArabic' : 'Kalpurush',
      fontSize: (arabic ? 17.0 : 12.5) * k,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      color: color,
      height: arabic ? 1.3 : 1.55,
    );

TextAlign _ta(DAlign a) {
  switch (a) {
    case DAlign.center:
      return TextAlign.center;
    case DAlign.end:
      return TextAlign.end;
    case DAlign.justify:
      return TextAlign.justify;
    case DAlign.start:
      return TextAlign.start;
  }
}

(List<_Seg>, List<_Seg>) _splitSegs(List<_Seg> segs, int off) {
  final a = <_Seg>[];
  final b = <_Seg>[];
  var pos = 0;
  for (final s in segs) {
    final end = pos + s.text.length;
    if (end <= off) {
      a.add(s);
    } else if (pos >= off) {
      b.add(s);
    } else {
      final k = off - pos;
      a.add(_Seg(s.text.substring(0, k), s.arabic));
      b.add(_Seg(s.text.substring(k), s.arabic));
    }
    pos = end;
  }
  return (a, b);
}

class _Renderer {
  final ui.Image? logo;
  _Renderer(this.logo);

  final List<ui.Picture> pages = [];
  late ui.PictureRecorder _rec;
  late Canvas _c;
  double _y = _mTop;
  int _pageNo = 0;

  double get _contentW => kPageW - 2 * _mx;
  double get _limit => kPageH - _mBottom;

  void startPage() {
    _pageNo++;
    _rec = ui.PictureRecorder();
    _c = Canvas(_rec);
    _c.scale(kRasterScale);
    _c.drawRect(const Rect.fromLTWH(0, 0, kPageW, kPageH), Paint()..color = Colors.white);
    _y = _mTop;
  }

  void endPage() {
    final tp = TextPainter(
      text: TextSpan(
        text: toBnDigits('$_pageNo'),
        style: const TextStyle(fontFamily: 'Kalpurush', fontSize: 11, color: Color(0xFF555555)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(_c, Offset((kPageW - tp.width) / 2, kPageH - 34));
    pages.add(_rec.endRecording());
  }

  void _newPage() {
    endPage();
    startPage();
  }

  bool _isRtl(String s) => isMostlyArabic(s);

  TextPainter _linePainter(BannerLine l, double width) {
    final color = l.pill ? kNavy : Colors.white;
    final span = TextSpan(children: [
      for (final r in splitRuns(l.text))
        TextSpan(text: r.text, style: _ts(r.arabic, l.bold, l.scale, color)),
    ]);
    return TextPainter(
      text: span,
      textDirection: _isRtl(l.text) ? TextDirection.rtl : TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(minWidth: width, maxWidth: width);
  }

  void banner(BannerBlock b) {
    const padV = 12.0, padH = 14.0;
    final hasLogo = logo != null;
    const logoBox = 62.0;
    final textW = _contentW - 2 * padH - (hasLogo ? 2 * (logoBox + 8) : 0);
    final tps = <TextPainter>[];
    var th = 0.0;
    for (final l in b.lines) {
      final tp = _linePainter(l, textW);
      tps.add(tp);
      th += tp.height + (l.pill ? 8 : 2);
    }
    final h = math.max(th, hasLogo ? logoBox : 0.0) + 2 * padV;
    final rect = Rect.fromLTWH(_mx, _y, _contentW, h);
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(10));

    _c.drawRRect(
      rr,
      Paint()..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [kNavy, kTeal]),
    );
    _c.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFF071B4A),
    );
    _c.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(4.5), const Radius.circular(7)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.white70,
    );

    if (hasLogo) {
      final cx = _mx + padH + logoBox / 2;
      final cy = _y + h / 2;
      _c.drawCircle(Offset(cx, cy), logoBox / 2, Paint()..color = Colors.white);
      final iw = logo!.width.toDouble(), ih = logo!.height.toDouble();
      final box = logoBox - 8;
      final k = math.min(box / iw, box / ih);
      _c.drawImageRect(
        logo!,
        Rect.fromLTWH(0, 0, iw, ih),
        Rect.fromCenter(center: Offset(cx, cy), width: iw * k, height: ih * k),
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    final tx = _mx + padH + (hasLogo ? logoBox + 8 : 0);
    var ty = _y + (h - th) / 2;
    for (var i = 0; i < tps.length; i++) {
      final tp = tps[i];
      final l = b.lines[i];
      if (l.pill) {
        final lw = tp.computeLineMetrics().first.width + 28;
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(tx + textW / 2, ty + 4 + tp.height / 2),
            width: lw,
            height: tp.height + 2,
          ),
          const Radius.circular(12),
        );
        _c.drawRRect(pill, Paint()..color = Colors.white);
        tp.paint(_c, Offset(tx, ty + 4));
        ty += tp.height + 8;
      } else {
        tp.paint(_c, Offset(tx, ty));
        ty += tp.height + 2;
      }
    }
    _y += h + 10;
  }

  void row(RowBlock b) {
    final w = _contentW / 2;
    TextPainter mk(String t, TextAlign a) => TextPainter(
          text: TextSpan(children: [
            for (final r in splitRuns(t))
              TextSpan(text: r.text, style: _ts(r.arabic, true, 1.0, Colors.black)),
          ]),
          textDirection: TextDirection.ltr,
          textAlign: a,
        )..layout(minWidth: w, maxWidth: w);
    final l = mk(b.left, TextAlign.left);
    final r = mk(b.right, TextAlign.right);
    final h = math.max(l.height, r.height);
    _y += 6;
    if (_y + h > _limit) _newPage();
    l.paint(_c, Offset(_mx, _y));
    r.paint(_c, Offset(_mx + w, _y));
    _y += h + 3;
    _c.drawLine(
      Offset(_mx, _y),
      Offset(_mx + _contentW, _y),
      Paint()
        ..color = const Color(0xFFB8CBE6)
        ..strokeWidth = 0.8,
    );
    _y += 8;
  }

  TextPainter _layout(List<_Seg> segs, ParaBlock b) {
    final color = Color(b.color);
    final span = TextSpan(children: [
      for (final s in segs) TextSpan(text: s.text, style: _ts(s.arabic, b.bold, b.scale, color)),
    ]);
    return TextPainter(
      text: span,
      textDirection: b.rtl ? TextDirection.rtl : TextDirection.ltr,
      textAlign: _ta(b.align),
    )..layout(minWidth: _contentW, maxWidth: _contentW);
  }

  void para(ParaBlock b) {
    var segs = [for (final r in splitRuns(b.text)) _Seg(r.text, r.arabic)];
    if (segs.isEmpty) return;
    if (_y > _mTop + 1) _y += b.before;

    // শিরোনামের পরে অন্তত কিছু জায়গা না থাকলে নতুন পেজ
    if (b.keepNext && _limit - _y < 90 && _y > _mTop + 1) _newPage();

    var guard = 0;
    while (guard++ < 500) {
      final tp = _layout(segs, b);
      final avail = _limit - _y;
      final h = tp.height;
      if (h <= avail) {
        tp.paint(_c, Offset(_mx, _y));
        _y += h + b.after;
        return;
      }
      final pageH = _limit - _mTop;
      if (b.keepTogether && h <= pageH && _y > _mTop + 1) {
        _newPage();
        continue;
      }
      final lines = tp.computeLineMetrics();
      var acc = 0.0;
      var fit = 0;
      for (final l in lines) {
        if (acc + l.height <= avail) {
          acc += l.height;
          fit++;
        } else {
          break;
        }
      }
      if (fit == 0) {
        if (_y > _mTop + 1) {
          _newPage();
          continue;
        }
        fit = 1;
        acc = lines.first.height;
      }
      if (fit >= lines.length) {
        tp.paint(_c, Offset(_mx, _y));
        _y += h + b.after;
        return;
      }
      final pos = tp.getPositionForOffset(Offset(b.rtl ? _contentW - 1 : 1, acc + 1));
      final start = tp.getLineBoundary(pos).start;
      final total = segs.fold<int>(0, (n, s) => n + s.text.length);
      if (start <= 0 || start >= total) {
        tp.paint(_c, Offset(_mx, _y));
        _y += h + b.after;
        return;
      }
      final (first, rest) = _splitSegs(segs, start);
      _layout(first, b).paint(_c, Offset(_mx, _y));
      _newPage();
      segs = rest;
    }
  }
}

Future<Uint8List> renderPdf(List<DocBlock> blocks) async {
  ui.Image? logoImg;
  for (final b in blocks) {
    if (b is BannerBlock && b.logo != null) {
      final codec = await ui.instantiateImageCodec(b.logo!.bytes);
      logoImg = (await codec.getNextFrame()).image;
    }
  }

  final r = _Renderer(logoImg)..startPage();
  for (final b in blocks) {
    if (b is BannerBlock) {
      r.banner(b);
    } else if (b is RowBlock) {
      r.row(b);
    } else if (b is ParaBlock) {
      r.para(b);
    }
  }
  r.endPage();

  final doc = pw.Document(title: 'ফতোয়া', creator: 'দারুল ইফতা');
  for (final pic in r.pages) {
    final img = await pic.toImage(
      (kPageW * kRasterScale).round(),
      (kPageH * kRasterScale).round(),
    );
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    final mem = pw.MemoryImage(bd!.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes));
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(mem, fit: pw.BoxFit.fill),
      ),
    );
  }
  return doc.save();
}
