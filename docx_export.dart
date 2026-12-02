import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import 'doc_model.dart';
import 'text_util.dart';
import 'zip.dart';

const _kBn = 'Kalpurush';
const _kAr = 'Traditional Arabic';
const _textW = 9906; // A4 (11906) - 2*1000 margin, twips

const _nsDoc =
    'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
    'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
    'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
    'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"';
const _xmlHead = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';
const _relNs = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

String _esc(String s) =>
    s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

String _hex(int argb) => (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

String _run(Run r, double scale, bool bold, int color, String? shade) {
  final b = bold ? '<w:b/><w:bCs/>' : '';
  final c = color == 0xFF000000 ? '' : '<w:color w:val="${_hex(color)}"/>';
  final sh = shade == null ? '' : '<w:shd w:val="clear" w:color="auto" w:fill="$shade"/>';
  final t = '<w:t xml:space="preserve">${_esc(r.text)}</w:t>';
  if (r.arabic) {
    final sz = (34 * scale).round();
    return '<w:r><w:rPr><w:rFonts w:ascii="$_kAr" w:hAnsi="$_kAr" w:cs="$_kAr" w:eastAsia="$_kAr"/>'
        '$b$c<w:sz w:val="$sz"/><w:szCs w:val="$sz"/>$sh<w:rtl/></w:rPr>$t</w:r>';
  }
  final sz = (25 * scale).round();
  return '<w:r><w:rPr><w:rFonts w:ascii="$_kBn" w:hAnsi="$_kBn" w:cs="$_kBn" w:eastAsia="$_kBn"/>'
      '$b$c<w:sz w:val="$sz"/><w:szCs w:val="$sz"/>$sh</w:rPr>$t</w:r>';
}

String _runs(String text, {double scale = 1, bool bold = false, int color = 0xFF000000, String? shade}) {
  final buf = StringBuffer();
  final lines = text.replaceAll('\r', '').split('\n');
  for (var i = 0; i < lines.length; i++) {
    if (i > 0) buf.write('<w:r><w:br/></w:r>');
    for (final r in splitRuns(lines[i])) {
      if (r.text.isEmpty) continue;
      buf.write(_run(r, scale, bold, color, shade));
    }
  }
  return buf.toString();
}

String _para(ParaBlock b) {
  String? jc;
  switch (b.align) {
    case DAlign.center:
      jc = 'center';
      break;
    case DAlign.justify:
      jc = 'both';
      break;
    case DAlign.end:
      jc = b.rtl ? 'left' : 'right';
      break;
    case DAlign.start:
      jc = null;
      break;
  }
  final ppr = StringBuffer('<w:pPr>');
  if (b.keepNext) ppr.write('<w:keepNext/>');
  if (b.keepTogether) ppr.write('<w:keepLines/>');
  if (b.rtl) ppr.write('<w:bidi/>');
  ppr.write('<w:spacing w:before="${(b.before * 20).round()}" w:after="${(b.after * 20).round()}" '
      'w:line="340" w:lineRule="auto"/>');
  if (jc != null) ppr.write('<w:jc w:val="$jc"/>');
  ppr.write('</w:pPr>');
  return '<w:p>$ppr${_runs(b.text, scale: b.scale, bold: b.bold, color: b.color)}</w:p>';
}

String _row(RowBlock b) {
  return '<w:p><w:pPr>'
      '<w:pBdr><w:bottom w:val="single" w:sz="4" w:space="4" w:color="B8CBE6"/></w:pBdr>'
      '<w:tabs><w:tab w:val="right" w:pos="$_textW"/></w:tabs>'
      '<w:spacing w:before="160" w:after="160"/></w:pPr>'
      '${_runs(b.left, bold: true)}<w:r><w:tab/></w:r>${_runs(b.right, bold: true)}</w:p>';
}

String _logoDrawing(LogoData l) {
  const maxPx = 64.0;
  final k = maxPx / (l.width > l.height ? l.width : l.height);
  final cx = (l.width * k * 9525).round();
  final cy = (l.height * k * 9525).round();
  return '<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0">'
      '<wp:extent cx="$cx" cy="$cy"/><wp:docPr id="1" name="Logo"/>'
      '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
      '<pic:pic><pic:nvPicPr><pic:cNvPr id="0" name="logo"/><pic:cNvPicPr/></pic:nvPicPr>'
      '<pic:blipFill><a:blip r:embed="rIdLogo"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
      '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$cx" cy="$cy"/></a:xfrm>'
      '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>'
      '</a:graphicData></a:graphic></wp:inline></w:drawing></w:r>';
}

String _bannerParas(BannerBlock b) {
  final buf = StringBuffer();
  for (var i = 0; i < b.lines.length; i++) {
    final l = b.lines[i];
    final last = i == b.lines.length - 1;
    final text = l.pill ? '  ${l.text}  ' : l.text;
    buf.write('<w:p><w:pPr>'
        '<w:spacing w:before="${i == 0 ? 0 : 20}" w:after="${last ? 0 : 20}"/>'
        '<w:jc w:val="center"/></w:pPr>'
        '${_runs(text, scale: l.scale, bold: l.bold, color: l.pill ? 0xFF0B2A6F : 0xFFFFFFFF, shade: l.pill ? 'FFFFFF' : null)}'
        '</w:p>');
  }
  return buf.toString();
}

String _banner(BannerBlock b) {
  const fill = '0B2A6F';
  String cell(int w, String inner) => '<w:tc><w:tcPr><w:tcW w:w="$w" w:type="dxa"/>'
      '<w:shd w:val="clear" w:color="auto" w:fill="$fill"/><w:vAlign w:val="center"/></w:tcPr>$inner</w:tc>';
  String grid(List<int> ws) =>
      '<w:tblGrid>${ws.map((w) => '<w:gridCol w:w="$w"/>').join()}</w:tblGrid>';

  final hasLogo = b.logo != null;
  final String cols;
  final String cells;
  if (hasLogo) {
    const side = 1500;
    const mid = _textW - 2 * side;
    cols = grid([side, mid, side]);
    cells = cell(
          side,
          '<w:p><w:pPr><w:spacing w:before="0" w:after="0"/><w:jc w:val="center"/></w:pPr>'
          '${_logoDrawing(b.logo!)}</w:p>',
        ) +
        cell(mid, _bannerParas(b)) +
        cell(side, '<w:p><w:pPr><w:spacing w:before="0" w:after="0"/></w:pPr></w:p>');
  } else {
    cols = grid([_textW]);
    cells = cell(_textW, _bannerParas(b));
  }
  const bd = 'w:val="double" w:sz="12" w:space="0" w:color="071B4A"';
  return '<w:tbl><w:tblPr><w:tblW w:w="$_textW" w:type="dxa"/><w:jc w:val="center"/>'
      '<w:tblBorders><w:top $bd/><w:left $bd/><w:bottom $bd/><w:right $bd/></w:tblBorders>'
      '<w:tblLayout w:type="fixed"/>'
      '<w:tblCellMar><w:top w:w="140" w:type="dxa"/><w:left w:w="100" w:type="dxa"/>'
      '<w:bottom w:w="140" w:type="dxa"/><w:right w:w="100" w:type="dxa"/></w:tblCellMar>'
      '</w:tblPr>$cols<w:tr><w:trPr><w:cantSplit/></w:trPr>$cells</w:tr></w:tbl>';
}

/// ECMA-376 ফন্ট অবফাসকেশন: প্রথম ৩২ বাইট GUID-এর বিপরীত বাইট দিয়ে XOR।
Uint8List _obfuscate(Uint8List data, String guid) {
  final hex = guid.replaceAll(RegExp(r'[{}\-]'), '');
  final key = <int>[
    for (var i = 0; i < 32; i += 2) int.parse(hex.substring(i, i + 2), radix: 16),
  ].reversed.toList();
  final out = Uint8List.fromList(data);
  for (var i = 0; i < 32 && i < out.length; i++) {
    out[i] ^= key[i % 16];
  }
  return out;
}

Uint8List _u8(String s) => Uint8List.fromList(utf8.encode(s));

Future<Uint8List> renderDocx(List<DocBlock> blocks) async {
  final kalBd = await rootBundle.load('assets/fonts/Kalpurush.ttf');
  final araBd = await rootBundle.load('assets/fonts/TraditionalArabic.ttf');
  final kal = kalBd.buffer.asUint8List(kalBd.offsetInBytes, kalBd.lengthInBytes);
  final ara = araBd.buffer.asUint8List(araBd.offsetInBytes, araBd.lengthInBytes);
  const g1 = '{3F2A91C4-7B5D-4E68-9A1B-0C2D4E6F8A10}';
  const g2 = '{8C41D7E2-5A39-4B0F-A6D2-1E7F9B3C5D24}';

  LogoData? logo;
  final body = StringBuffer();
  for (final b in blocks) {
    if (b is BannerBlock) {
      logo = b.logo;
      body.write(_banner(b));
    } else if (b is RowBlock) {
      body.write(_row(b));
    } else if (b is ParaBlock) {
      body.write(_para(b));
    }
  }

  final document = '$_xmlHead<w:document $_nsDoc><w:body>$body'
      '<w:sectPr><w:footerReference w:type="default" r:id="rIdFooter"/>'
      '<w:pgSz w:w="11906" w:h="16838"/>'
      '<w:pgMar w:top="1000" w:right="1000" w:bottom="1000" w:left="1000" '
      'w:header="500" w:footer="500" w:gutter="0"/></w:sectPr></w:body></w:document>';

  final footer = '$_xmlHead<w:ftr $_nsDoc><w:p><w:pPr><w:jc w:val="center"/></w:pPr>'
      '<w:r><w:fldChar w:fldCharType="begin"/></w:r>'
      '<w:r><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r>'
      '<w:r><w:fldChar w:fldCharType="separate"/></w:r>'
      '<w:r><w:t>1</w:t></w:r>'
      '<w:r><w:fldChar w:fldCharType="end"/></w:r></w:p></w:ftr>';

  const styles = '$_xmlHead<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
      '<w:docDefaults><w:rPrDefault><w:rPr>'
      '<w:rFonts w:ascii="$_kBn" w:hAnsi="$_kBn" w:cs="$_kBn" w:eastAsia="$_kBn"/>'
      '<w:sz w:val="25"/><w:szCs w:val="25"/><w:lang w:val="bn-BD" w:bidi="ar-SA"/>'
      '</w:rPr></w:rPrDefault><w:pPrDefault><w:pPr>'
      '<w:spacing w:after="120" w:line="340" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>'
      '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style>'
      '<w:style w:type="table" w:default="1" w:styleId="TableNormal"><w:name w:val="Normal Table"/>'
      '<w:uiPriority w:val="99"/><w:semiHidden/><w:unhideWhenUsed/>'
      '<w:tblPr><w:tblInd w:w="0" w:type="dxa"/><w:tblCellMar>'
      '<w:top w:w="0" w:type="dxa"/><w:left w:w="108" w:type="dxa"/>'
      '<w:bottom w:w="0" w:type="dxa"/><w:right w:w="108" w:type="dxa"/>'
      '</w:tblCellMar></w:tblPr></w:style></w:styles>';

  const settings = '$_xmlHead<w:settings xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
      '<w:embedTrueTypeFonts/><w:defaultTabStop w:val="720"/></w:settings>';

  const fontTable = '$_xmlHead<w:fonts xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
      'xmlns:r="$_relNs">'
      '<w:font w:name="$_kBn"><w:charset w:val="01"/><w:family w:val="auto"/><w:pitch w:val="variable"/>'
      '<w:embedRegular r:id="rId1" w:fontKey="$g1"/></w:font>'
      '<w:font w:name="$_kAr"><w:charset w:val="B2"/><w:family w:val="roman"/><w:pitch w:val="variable"/>'
      '<w:embedRegular r:id="rId2" w:fontKey="$g2"/></w:font></w:fonts>';

  const fontRels = '$_xmlHead<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="$_relNs/font" Target="fonts/font1.odttf"/>'
      '<Relationship Id="rId2" Type="$_relNs/font" Target="fonts/font2.odttf"/></Relationships>';

  final logoExt = logo?.ext ?? 'png';
  final docRels = '$_xmlHead<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rIdStyles" Type="$_relNs/styles" Target="styles.xml"/>'
      '<Relationship Id="rIdSettings" Type="$_relNs/settings" Target="settings.xml"/>'
      '<Relationship Id="rIdFonts" Type="$_relNs/fontTable" Target="fontTable.xml"/>'
      '<Relationship Id="rIdFooter" Type="$_relNs/footer" Target="footer1.xml"/>'
      '${logo != null ? '<Relationship Id="rIdLogo" Type="$_relNs/image" Target="media/logo.$logoExt"/>' : ''}'
      '</Relationships>';

  const contentTypes = '$_xmlHead<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Default Extension="png" ContentType="image/png"/>'
      '<Default Extension="jpeg" ContentType="image/jpeg"/>'
      '<Default Extension="odttf" ContentType="application/vnd.openxmlformats-officedocument.obfuscatedFont"/>'
      '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
      '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
      '<Override PartName="/word/settings.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.settings+xml"/>'
      '<Override PartName="/word/fontTable.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.fontTable+xml"/>'
      '<Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/>'
      '</Types>';

  const rootRels = '$_xmlHead<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="$_relNs/officeDocument" Target="word/document.xml"/></Relationships>';

  return buildZip([
    ZipEntry('[Content_Types].xml', _u8(contentTypes)),
    ZipEntry('_rels/.rels', _u8(rootRels)),
    ZipEntry('word/document.xml', _u8(document)),
    ZipEntry('word/_rels/document.xml.rels', _u8(docRels)),
    ZipEntry('word/styles.xml', _u8(styles)),
    ZipEntry('word/settings.xml', _u8(settings)),
    ZipEntry('word/fontTable.xml', _u8(fontTable)),
    ZipEntry('word/_rels/fontTable.xml.rels', _u8(fontRels)),
    ZipEntry('word/footer1.xml', _u8(footer)),
    ZipEntry('word/fonts/font1.odttf', _obfuscate(kal, g1)),
    ZipEntry('word/fonts/font2.odttf', _obfuscate(ara, g2)),
    if (logo != null) ZipEntry('word/media/logo.$logoExt', logo.bytes),
  ]);
}
