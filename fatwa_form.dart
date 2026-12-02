import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_state.dart';
import '../export/export_service.dart';
import '../export/text_util.dart';
import '../models.dart';
import '../services/cloud.dart';
import '../theme.dart';
import 'auth.dart';

class _EvCtl {
  final TextEditingController ref;
  final TextEditingController text;
  _EvCtl(String r, String t)
      : ref = TextEditingController(text: r),
        text = TextEditingController(text: t);
  void dispose() {
    ref.dispose();
    text.dispose();
  }
}

class FatwaFormScreen extends StatefulWidget {
  final Fatwa? fatwa;
  const FatwaFormScreen({super.key, this.fatwa});

  @override
  State<FatwaFormScreen> createState() => _FatwaFormScreenState();
}

class _FatwaFormScreenState extends State<FatwaFormScreen> {
  late Fatwa _f;
  final _number = TextEditingController();
  final _date = TextEditingController();
  final _subject = TextEditingController();
  final _question = TextEditingController();
  final _questioner = TextEditingController();
  final _address = TextEditingController();
  final _answer = TextEditingController();
  final _mufti = TextEditingController();
  final _muftiDetails = TextEditingController();
  final List<_EvCtl> _evs = [];
  Timer? _debounce;
  bool _busy = false;
  bool _loading = false; // ফর্মে ডেটা বসানোর সময় খসড়া-সেভ বন্ধ থাকে

  String get _draftKey => 'draft_${_f.id ?? 'new'}';

  List<TextEditingController> get _fixed => [
        _number,
        _date,
        _subject,
        _question,
        _questioner,
        _address,
        _answer,
        _mufti,
        _muftiDetails,
      ];

  @override
  void initState() {
    super.initState();
    _f = widget.fatwa ?? Fatwa.blank();
    for (final c in _fixed) {
      c.addListener(_onChanged);
    }
    _apply(_f, rebuild: false);
    _loadDraft();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in _fixed) {
      c.dispose();
    }
    for (final e in _evs) {
      e.dispose();
    }
    super.dispose();
  }

  void _apply(Fatwa f, {bool rebuild = true}) {
    _loading = true;
    _number.text = f.number;
    _date.text = f.date;
    _subject.text = f.subject;
    _question.text = f.question;
    _questioner.text = f.questioner;
    _address.text = f.address;
    _answer.text = f.answer;
    _mufti.text = f.muftiName;
    _muftiDetails.text = f.muftiDetails;
    for (final e in _evs) {
      e.dispose();
    }
    _evs.clear();
    for (final e in f.evidences) {
      _evs.add(_newEv(e.ref, e.text));
    }
    if (_evs.isEmpty) _evs.add(_newEv('', ''));
    _loading = false;
    if (rebuild && mounted) setState(() {});
  }

  _EvCtl _newEv(String r, String t) {
    final e = _EvCtl(r, t);
    e.ref.addListener(_onChanged);
    e.text.addListener(_onChanged);
    return e;
  }

  Fatwa _collect() => Fatwa(
        id: _f.id,
        number: _number.text.trim(),
        date: _date.text.trim(),
        subject: _subject.text.trim(),
        question: _question.text.trim(),
        questioner: _questioner.text.trim(),
        address: _address.text.trim(),
        answer: _answer.text.trim(),
        muftiName: _mufti.text.trim(),
        muftiDetails: _muftiDetails.text.trim(),
        evidences: _evs.map((e) => Evidence(ref: e.ref.text.trim(), text: e.text.text.trim())).toList(),
      );

  // ---------- লোকাল খসড়া ----------
  void _onChanged() {
    if (_loading) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), _saveDraft);
  }

  Future<void> _saveDraft() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_draftKey, jsonEncode(_collect().toMap()));
    } catch (_) {}
  }

  Future<void> _loadDraft() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString(_draftKey);
      if (s == null) return;
      final f = Fatwa.fromMap(jsonDecode(s) as Map<String, dynamic>, id: _f.id);
      _apply(f);
      if (mounted) snack(context, 'অসংরক্ষিত খসড়া ফিরিয়ে আনা হয়েছে');
    } catch (_) {}
  }

  Future<void> _clearDraft() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('draft_new');
    if (_f.id != null) await p.remove('draft_${_f.id}');
  }

  Future<void> _resetForm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('ফর্ম খালি করবেন?'),
        content: const Text('এখনকার সব লেখা মুছে যাবে।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('হ্যাঁ')),
        ],
      ),
    );
    if (ok != true) return;
    await _clearDraft();
    _apply(Fatwa(id: _f.id, date: todayBn()));
  }

  // ---------- দলীল ----------
  void _addEv() {
    if (_evs.length >= kMaxEvidence) {
      snack(context, 'সর্বোচ্চ ${toBnDigits('$kMaxEvidence')}টি দলীল যোগ করা যাবে');
      return;
    }
    setState(() => _evs.add(_newEv('', '')));
  }

  void _removeEv(int i) {
    setState(() {
      if (_evs.length == 1) {
        _evs[0].ref.clear();
        _evs[0].text.clear();
      } else {
        _evs.removeAt(i).dispose();
      }
    });
    _onChanged();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) _date.text = toBnDigits('${two(d.day)}/${two(d.month)}/${d.year}');
  }

  // ---------- এক্সপোর্ট ----------
  Future<void> _export({required bool pdf}) async {
    final f = _collect();
    if (f.subject.isEmpty && f.question.isEmpty && f.answer.isEmpty) {
      snack(context, 'অন্তত বিষয়, প্রশ্ন বা জবাব লিখুন');
      return;
    }
    setState(() => _busy = true);
    try {
      final path = await ExportService.exportAndSave(f, pdf: pdf);
      if (mounted && path != null) {
        snack(context, pdf ? 'PDF সংরক্ষিত হয়েছে' : 'Word ফাইল সংরক্ষিত হয়েছে');
      }
    } catch (e) {
      if (mounted) snack(context, 'এক্সপোর্ট ব্যর্থ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- ক্লাউড সেভ ----------
  Future<void> _save() async {
    final app = AppState.instance;
    final user = app.user;
    if (user == null) {
      snack(context, 'ক্লাউডে সেভ করতে আগে লগইন করুন (খসড়া ফোনে নিরাপদ আছে)');
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
      return;
    }
    final f = _collect();
    if (f.subject.isEmpty && f.question.isEmpty && f.answer.isEmpty) {
      snack(context, 'অন্তত বিষয়, প্রশ্ন বা জবাব লিখুন');
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await Cloud.save(user.uid, f);
      _f.id = r.id;
      if (r.synced) await _clearDraft();
      if (mounted) {
        snack(
          context,
          r.synced
              ? 'ফতোয়া সংরক্ষিত হয়েছে'
              : 'ইন্টারনেট নেই। অনলাইনে এলে নিজে থেকেই সেভ হবে; খসড়া ফোনে আছে।',
        );
      }
    } catch (e) {
      if (mounted) snack(context, 'সেভ ব্যর্থ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- UI ----------
  Widget _field(
    TextEditingController c,
    String label, {
    int lines = 1,
    String? hint,
    Widget? suffix,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        readOnly: readOnly,
        onTap: onTap,
        minLines: lines,
        maxLines: lines == 1 ? 1 : null,
        keyboardType: lines == 1 ? TextInputType.text : TextInputType.multiline,
        decoration: InputDecoration(labelText: label, hintText: hint, suffixIcon: suffix),
      ),
    );
  }

  Widget _evCard(int i) {
    final e = _evs[i];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8FE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kRoyal.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: kRoyal,
                child: Text(toBnDigits('${i + 1}'),
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text('দলীল ${toBnDigits('${i + 1}')}',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: kNavy)),
              ),
              IconButton(
                tooltip: 'মুছুন',
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                onPressed: () => _removeEv(i),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _field(e.ref, 'সূত্র / কিতাবের নাম', hint: 'جاء في البدايع الصنائع'),
          _field(e.text, 'ইবারত', lines: 3, hint: 'الصلاة فرض'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = _f.id != null;
    return Scaffold(
      appBar: gradientAppBar(
        editing ? 'ফতোয়া সম্পাদনা' : 'ফতোয়া তৈরী করুন',
        actions: [
          IconButton(
            tooltip: 'ফর্ম খালি করুন',
            icon: const Icon(Icons.delete_sweep),
            onPressed: _resetForm,
          ),
        ],
      ),
      bottomNavigationBar: const AppFooter(),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            SectionCard(
              title: 'মূল তথ্য',
              icon: Icons.description,
              children: [
                _field(_number, 'ফতোয়া নং'),
                _field(
                  _date,
                  'তারিখ',
                  suffix: IconButton(
                    icon: const Icon(Icons.calendar_month),
                    onPressed: _pickDate,
                  ),
                ),
                _field(_subject, 'বিষয়'),
                _field(_question, 'প্রশ্ন', lines: 5),
              ],
            ),
            SectionCard(
              title: 'প্রশ্নকারী',
              icon: Icons.person,
              children: [
                _field(_questioner, 'প্রশ্নকারীর নাম'),
                _field(_address, 'প্রশ্নকারীর ঠিকানা', lines: 2),
              ],
            ),
            SectionCard(
              title: 'জবাব',
              icon: Icons.menu_book,
              children: [_field(_answer, 'জবাব (ফতোয়া)', lines: 8)],
            ),
            SectionCard(
              title: 'দলীল (${toBnDigits('${_evs.length}')}/${toBnDigits('$kMaxEvidence')})',
              icon: Icons.format_quote,
              children: [
                for (var i = 0; i < _evs.length; i++) _evCard(i),
                OutlinedButton.icon(
                  onPressed: _evs.length >= kMaxEvidence ? null : _addEv,
                  icon: const Icon(Icons.add),
                  label: const Text('আরেকটি দলীল যোগ করুন'),
                ),
              ],
            ),
            SectionCard(
              title: 'মুফতীর তথ্যাদি',
              icon: Icons.verified_user,
              children: [
                _field(_mufti, 'মুফতীর নাম'),
                _field(_muftiDetails, 'মুফতীর বিবরণ', lines: 2),
              ],
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(child: CircularProgressIndicator()),
              ),
            FilledButton.icon(
              onPressed: _busy ? null : () => _export(pdf: true),
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('পিডিএফ ডাউনলোড'),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _busy ? null : () => _export(pdf: false),
              icon: const Icon(Icons.description),
              label: const Text('ওয়ার্ড ফাইল ডাউনলোড'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.cloud_upload),
              label: const Text('ফতোয়া সেভ করুন'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
