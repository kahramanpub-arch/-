import 'dart:typed_data';

import 'export/text_util.dart';

const kDefaultNameBn = 'দারুননাজাত আইডিয়াল মাদরাসা কিতাব বিভাগ';
const kDefaultNameEn = 'Darunnazat Ideal Madrasah kitab Division';
const kDefaultNameAr = 'مدرسة دار النجاة ايديال الشعبة للكتاب';
const kDefaultAddress = 'পূর্ন বক্সনগর, সারুলিয়া, ডেমরা, ঢাকা';
const kMaxEvidence = 20;

class Evidence {
  String ref;
  String text;
  Evidence({this.ref = '', this.text = ''});

  bool get isEmpty => ref.trim().isEmpty && text.trim().isEmpty;

  Map<String, dynamic> toMap() => {'ref': ref, 'text': text};

  factory Evidence.fromMap(Map<String, dynamic> m) =>
      Evidence(ref: (m['ref'] ?? '').toString(), text: (m['text'] ?? '').toString());
}

class Fatwa {
  String? id;
  String number;
  String date;
  String subject;
  String question;
  String questioner;
  String address;
  String answer;
  String muftiName;
  String muftiDetails;
  List<Evidence> evidences;

  Fatwa({
    this.id,
    this.number = '',
    this.date = '',
    this.subject = '',
    this.question = '',
    this.questioner = '',
    this.address = '',
    this.answer = '',
    this.muftiName = '',
    this.muftiDetails = '',
    List<Evidence>? evidences,
  }) : evidences = evidences ?? [];

  factory Fatwa.blank() => Fatwa(date: todayBn());

  Map<String, dynamic> toMap() => {
        'number': number,
        'date': date,
        'subject': subject,
        'question': question,
        'questioner': questioner,
        'address': address,
        'answer': answer,
        'muftiName': muftiName,
        'muftiDetails': muftiDetails,
        'evidences': evidences.map((e) => e.toMap()).toList(),
      };

  factory Fatwa.fromMap(Map<String, dynamic> m, {String? id}) {
    String s(String k) => (m[k] ?? '').toString();
    final ev = <Evidence>[];
    final raw = m['evidences'];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) ev.add(Evidence.fromMap(Map<String, dynamic>.from(e)));
      }
    }
    return Fatwa(
      id: id,
      number: s('number'),
      date: s('date'),
      subject: s('subject'),
      question: s('question'),
      questioner: s('questioner'),
      address: s('address'),
      answer: s('answer'),
      muftiName: s('muftiName'),
      muftiDetails: s('muftiDetails'),
      evidences: ev,
    );
  }
}

class Profile {
  String madrasahName;
  String address;
  Uint8List? logo;
  Profile({this.madrasahName = '', this.address = '', this.logo});

  /// নাম খালি থাকলে ডিফল্ট ৩-ভাষার হেডার ব্যবহার হবে।
  bool get isDefault => madrasahName.trim().isEmpty;
}
