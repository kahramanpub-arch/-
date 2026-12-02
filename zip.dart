import 'dart:convert';
import 'dart:typed_data';

/// ছোট ZIP লেখক (compression ছাড়া) — DOCX তৈরির জন্য যথেষ্ট।
class ZipEntry {
  final String name;
  final Uint8List data;
  ZipEntry(this.name, this.data);
}

final List<int> _crcTable = () {
  final t = List<int>.filled(256, 0);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
    }
    t[n] = c;
  }
  return t;
}();

int _crc32(Uint8List data) {
  var c = 0xFFFFFFFF;
  for (final b in data) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

Uint8List buildZip(List<ZipEntry> entries) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  for (final e in entries) {
    final name = utf8.encode(e.name);
    final crc = _crc32(e.data);
    final size = e.data.length;
    final offset = out.length;

    final lh = ByteData(30);
    lh.setUint32(0, 0x04034b50, Endian.little);
    lh.setUint16(4, 20, Endian.little);
    lh.setUint16(6, 0x0800, Endian.little);
    lh.setUint16(8, 0, Endian.little);
    lh.setUint16(10, 0, Endian.little);
    lh.setUint16(12, 0x21, Endian.little);
    lh.setUint32(14, crc, Endian.little);
    lh.setUint32(18, size, Endian.little);
    lh.setUint32(22, size, Endian.little);
    lh.setUint16(26, name.length, Endian.little);
    lh.setUint16(28, 0, Endian.little);
    out.add(lh.buffer.asUint8List());
    out.add(name);
    out.add(e.data);

    final ch = ByteData(46);
    ch.setUint32(0, 0x02014b50, Endian.little);
    ch.setUint16(4, 20, Endian.little);
    ch.setUint16(6, 20, Endian.little);
    ch.setUint16(8, 0x0800, Endian.little);
    ch.setUint16(10, 0, Endian.little);
    ch.setUint16(12, 0, Endian.little);
    ch.setUint16(14, 0x21, Endian.little);
    ch.setUint32(16, crc, Endian.little);
    ch.setUint32(20, size, Endian.little);
    ch.setUint32(24, size, Endian.little);
    ch.setUint16(28, name.length, Endian.little);
    ch.setUint16(30, 0, Endian.little);
    ch.setUint16(32, 0, Endian.little);
    ch.setUint16(34, 0, Endian.little);
    ch.setUint16(36, 0, Endian.little);
    ch.setUint32(38, 0, Endian.little);
    ch.setUint32(42, offset, Endian.little);
    central.add(ch.buffer.asUint8List());
    central.add(name);
  }
  final cdOffset = out.length;
  final cd = central.toBytes();
  out.add(cd);

  final end = ByteData(22);
  end.setUint32(0, 0x06054b50, Endian.little);
  end.setUint16(4, 0, Endian.little);
  end.setUint16(6, 0, Endian.little);
  end.setUint16(8, entries.length, Endian.little);
  end.setUint16(10, entries.length, Endian.little);
  end.setUint32(12, cd.length, Endian.little);
  end.setUint32(16, cdOffset, Endian.little);
  end.setUint16(20, 0, Endian.little);
  out.add(end.buffer.asUint8List());
  return out.toBytes();
}
