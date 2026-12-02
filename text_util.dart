/// বাংলা/আরবি টেক্সট আলাদা করার সহায়ক ফাংশন।

class Run {
  final String text;
  final bool arabic;
  const Run(this.text, this.arabic);
}

bool isArabicRune(int r) =>
    (r >= 0x0600 && r <= 0x06FF) ||
    (r >= 0x0750 && r <= 0x077F) ||
    (r >= 0x08A0 && r <= 0x08FF) ||
    (r >= 0xFB50 && r <= 0xFDFF) ||
    (r >= 0xFE70 && r <= 0xFEFF);

bool _neutral(int r) =>
    r <= 0x40 ||
    (r >= 0x5B && r <= 0x60) ||
    (r >= 0x7B && r <= 0xBF) ||
    (r >= 0x2000 && r <= 0x206F);

bool hasArabic(String s) => s.runes.any(isArabicRune);

bool isMostlyArabic(String s) {
  var a = 0, o = 0;
  for (final r in s.runes) {
    if (isArabicRune(r)) {
      a++;
    } else if (!_neutral(r)) {
      o++;
    }
  }
  return a > o;
}

/// টেক্সটকে আরবি ও বাংলা(+ল্যাটিন) রানে ভাগ করে।
/// স্পেস, যতিচিহ্ন, ZWJ/ZWNJ আগের রানের সাথে থাকে।
List<Run> splitRuns(String text) {
  final runs = <Run>[];
  final buf = StringBuffer();
  bool? cur;
  for (final r in text.runes) {
    bool? s;
    if (isArabicRune(r)) {
      s = true;
    } else if (_neutral(r)) {
      s = null;
    } else {
      s = false;
    }
    if (s == null) {
      buf.writeCharCode(r);
      continue;
    }
    if (cur == null) {
      cur = s;
      buf.writeCharCode(r);
      continue;
    }
    if (s != cur) {
      runs.add(Run(buf.toString(), cur));
      buf.clear();
      cur = s;
    }
    buf.writeCharCode(r);
  }
  if (buf.isNotEmpty) runs.add(Run(buf.toString(), cur ?? false));
  return runs;
}

const _bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

String toBnDigits(String s) {
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final c = ch.codeUnitAt(0);
    b.write(c >= 0x30 && c <= 0x39 ? _bn[c - 0x30] : ch);
  }
  return b.toString();
}

/// আরবি-হিন্দি অঙ্ক: ١ ٢ ٣ ...
String toArDigits(int n) =>
    n.toString().split('').map((d) => String.fromCharCode(0x0660 + int.parse(d))).join();

String two(int n) => n.toString().padLeft(2, '0');

String todayBn() {
  final n = DateTime.now();
  return toBnDigits('${two(n.day)}/${two(n.month)}/${n.year}');
}
