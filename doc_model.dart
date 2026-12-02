import 'dart:typed_data';
import 'dart:ui' as ui;

import '../models.dart';
import 'text_util.dart';

/// PDF ও DOCX — দুটোই এই একই ব্লক-তালিকা থেকে তৈরি হয়,
/// তাই দুই ফাইলের বিন্যাস একই থাকে।

enum DAlign { start, center, end, justify }

abstract class DocBlock {
  const DocBlock();
}

class LogoData {
  final Uint8List bytes;
  final int width;
  final int height;
  final String ext; // png | jpeg
  const LogoData(this.bytes, this.width, this.height, this.ext);

  static Future<LogoData?> fromBytes(Uint8List? b) async {
    if (b == null || b.length < 8) return null;
    final isPng = b[0] == 0x89 && b[1] == 0x50;
    final isJpg = b[0] == 0xFF && b[1] == 0xD8;
    if (!isPng && !isJpg) return null;
    try {
      final codec = await ui.instantiateImageCodec(b);
      final fr = await codec.getNextFrame();
      return LogoData(b, fr.image.width, fr.image.height, isPng ? 'png' : 'jpeg');
    } catch (_) {
      return null;
    }
  }
}

/// ব্যবহারকারীর লোগো ছোট করে PNG বানায় (সর্বোচ্চ ৩০০px)।
Future<Uint8List?> normalizeLogo(Uint8List bytes) async {
  try {
    final probe = await ui.instantiateImageCodec(bytes);
    final f0 = await probe.getNextFrame();
    final w = f0.image.width, h = f0.image.height;
    final codec = w >= h
        ? await ui.instantiateImageCodec(bytes, targetWidth: w > 300 ? 300 : w)
        : await ui.instantiateImageCodec(bytes, targetHeight: h > 300 ? 300 : h);
    final fr = await codec.getNextFrame();
    final bd = await fr.image.toByteData(format: ui.ImageByteFormat.png);
    if (bd == null) return null;
    return bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
  } catch (_) {
    return null;
  }
}

class BannerLine {
  final String text;
  final double scale;
  final bool bold;
  final bool pill;
  const BannerLine(this.text, {this.scale = 1, this.bold = true, this.pill = false});
}

class BannerBlock extends DocBlock {
  final List<BannerLine> lines;
  final LogoData? logo;
  const BannerBlock(this.lines, this.logo);
}

class RowBlock extends DocBlock {
  final String left;
  final String right;
  const RowBlock(this.left, this.right);
}

class ParaBlock extends DocBlock {
  final String text;
  final DAlign align;
  final bool rtl;
  final bool bold;
  final bool keepNext;
  final bool keepTogether;
  final double scale;
  final double before;
  final double after;
  final int color;
  const ParaBlock(
    this.text, {
    this.align = DAlign.start,
    this.rtl = false,
    this.bold = false,
    this.keepNext = false,
    this.keepTogether = false,
    this.scale = 1.0,
    this.before = 0,
    this.after = 6,
    this.color = 0xFF000000,
  });
}

String _clean(String s) => s.replaceAll('\r', '').trim();

Future<List<DocBlock>> buildFatwaBlocks(Fatwa f, Profile p) async {
  final logo = await LogoData.fromBytes(p.logo);
  final custom = !p.isDefault;
  final instName = custom ? p.madrasahName.trim() : kDefaultNameBn;
  final addr = p.address.trim().isNotEmpty ? p.address.trim() : (custom ? '' : kDefaultAddress);

  final banner = custom
      ? [
          BannerLine(instName, scale: 1.5),
          const BannerLine('ইফতা বিভাগ', scale: 1.1, pill: true),
        ]
      : [
          const BannerLine(kDefaultNameBn, scale: 1.4),
          const BannerLine(kDefaultNameEn, scale: 1.0),
          const BannerLine(kDefaultNameAr, scale: 1.2, bold: false),
          const BannerLine('ইফতা বিভাগ', scale: 1.1, pill: true),
        ];

  final b = <DocBlock>[
    BannerBlock(banner, logo),
    RowBlock(
      'ফতোয়া নং : ${_clean(f.number)}',
      'তারিখ : ${_clean(f.date)}',
    ),
    ParaBlock(
      ['মাননীয় মুফতী সাহেব', instName, if (addr.isNotEmpty) addr].join('\n'),
      keepTogether: true,
      after: 10,
    ),
    ParaBlock('বিষয় : ${_clean(f.subject)}', bold: true, scale: 1.05, after: 10, keepTogether: true),
    const ParaBlock('السلام عليكم ورحمة الله', after: 2, keepNext: true),
    ParaBlock('মুহতারাম, ${_clean(f.question)}', align: DAlign.justify, after: 12),
    ParaBlock(
      [
        'নিবেদক',
        if (_clean(f.questioner).isNotEmpty) _clean(f.questioner),
        if (_clean(f.address).isNotEmpty) _clean(f.address),
      ].join('\n'),
      keepTogether: true,
      after: 14,
    ),
  ];

  if (_clean(f.answer).isNotEmpty) {
    final ans = _clean(f.answer);
    b.add(const ParaBlock('জবাব :', bold: true, scale: 1.08, keepNext: true, after: 3));
    b.add(ParaBlock(ans, align: DAlign.justify, rtl: isMostlyArabic(ans), after: 12));
  }

  final evs = f.evidences.where((e) => !e.isEmpty).take(kMaxEvidence).toList();
  if (evs.isNotEmpty) {
    b.add(const ParaBlock(
      'الادلة الشرعية',
      align: DAlign.center,
      bold: true,
      scale: 1.15,
      keepNext: true,
      before: 4,
      after: 6,
    ));
    for (var i = 0; i < evs.length; i++) {
      final no = '(${toArDigits(i + 1)})';
      final ref = _clean(evs[i].ref);
      final txt = _clean(evs[i].text);
      if (ref.isNotEmpty) {
        b.add(ParaBlock('$no $ref',
            rtl: isMostlyArabic(ref), keepNext: txt.isNotEmpty, bold: true, after: 2));
        if (txt.isNotEmpty) {
          b.add(ParaBlock(txt, rtl: isMostlyArabic(txt), after: 8));
        }
      } else {
        b.add(ParaBlock('$no $txt', rtl: isMostlyArabic(txt), after: 8));
      }
    }
  }

  b.add(ParaBlock(
    [
      'জবাব প্রদানে',
      if (_clean(f.muftiName).isNotEmpty) _clean(f.muftiName),
      if (_clean(f.muftiDetails).isNotEmpty) _clean(f.muftiDetails),
    ].join('\n'),
    align: DAlign.end,
    keepTogether: true,
    before: 18,
    after: 0,
  ));
  return b;
}
