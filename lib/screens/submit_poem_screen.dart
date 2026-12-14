import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class SubmitPoemScreen extends StatefulWidget {
  const SubmitPoemScreen({super.key});

  @override
  State<SubmitPoemScreen> createState() => _SubmitPoemScreenState();
}

class _SubmitPoemScreenState extends State<SubmitPoemScreen> {
  final _titleCtrl = TextEditingController();
  final _poetNameCtrl = TextEditingController();
  final _textCtrl = TextEditingController();
  final _pubInfoCtrl = TextEditingController();
  final _pubDateCtrl = TextEditingController();

  String _uploaderType = 'self';
  String _category = '';
  String _subcategory = '';
  List<String> _categories = [];
  List<String> _subcategories = [];
  bool _districtConfirmed = true;
  bool _rightsConfirmed = true;
  File? _coverFile;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final m = ApiService.currentMember;
    if (m != null && m['identity_type'] == 'poet') {
      _uploaderType = 'self';
      _poetNameCtrl.text = (m['name'] ?? '').toString();
    } else {
      _uploaderType = 'third_party';
    }
    _loadTaxonomy();
  }

  Future<void> _loadTaxonomy() async {
    final res = await ApiService.get('/home.php');
    if (!mounted) return;
    if (res['ok'] == true) {
      final cats = ((res['categories'] as List<dynamic>?) ?? []).map((e) => e.toString()).toList();
      final subs = ((res['subcategories'] as List<dynamic>?) ?? []).map((e) => e.toString()).toList();
      setState(() {
        _categories = cats;
        _subcategories = subs;
        if (cats.isNotEmpty) _category = cats.first;
        if (subs.isNotEmpty) _subcategory = subs.first;
      });
    }
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final res = await ApiService.postMultipart(
      '/poem_manage.php',
      {
        'action': 'submit',
        'title': _titleCtrl.text.trim(),
        'poet_name': _poetNameCtrl.text.trim(),
        'uploader_type': _uploaderType,
        'poem_text': _textCtrl.text.trim(),
        'category': _category,
        'subcategory': _subcategory,
        'publication_info': _pubInfoCtrl.text.trim(),
        'publication_date': _pubDateCtrl.text.trim(),
        'district_notice_confirmed': _districtConfirmed ? '1' : '0',
        'rights_confirmed': (_uploaderType == 'self' && _rightsConfirmed) ? '1' : '0',
        'permission_confirmed': (_uploaderType == 'third_party' && _rightsConfirmed) ? '1' : '0',
      },
      file: _coverFile,
      fileField: 'cover_image',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
    if (res['ok'] == true) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('নতুন কবিতা পাঠান')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'কবিতার নাম (বাংলায়) *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _uploaderType,
            decoration: const InputDecoration(labelText: 'কবিতাটি কে সংযোজন করছেন? *', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'self', child: Text('আমি কবি (নিজের কবিতা)')),
              DropdownMenuItem(value: 'third_party', child: Text('আমি অন্য কবির কবিতা সংযোজন করছি')),
            ],
            onChanged: (v) => setState(() => _uploaderType = v ?? 'self'),
          ),
          const SizedBox(height: 12),
          TextField(controller: _poetNameCtrl, decoration: const InputDecoration(labelText: 'কবির নাম (দক্ষিণ দিনাজপুর জেলা) *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          if (_categories.isNotEmpty)
            DropdownButtonFormField<String>(
              value: _categories.contains(_category) ? _category : _categories.first,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'বিভাগ *', border: OutlineInputBorder()),
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v ?? ''),
            ),
          const SizedBox(height: 12),
          if (_subcategories.isNotEmpty)
            DropdownButtonFormField<String>(
              value: _subcategories.contains(_subcategory) ? _subcategory : _subcategories.first,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'উপ-বিভাগ *', border: OutlineInputBorder()),
              items: _subcategories.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => _subcategory = v ?? ''),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _textCtrl,
            maxLines: 14,
            decoration: const InputDecoration(labelText: 'সম্পূর্ণ কবিতা *', alignLabelWithHint: true, border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(controller: _pubInfoCtrl, decoration: const InputDecoration(labelText: 'পূর্বে প্রকাশিত হলে প্রকাশনা তথ্য (ঐচ্ছিক)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.image),
            label: Text(_coverFile == null ? 'প্রতীকী ছবি যোগ করুন (ঐচ্ছিক, <200 KB)' : 'ছবি নির্বাচিত ✓'),
            onPressed: () async {
              final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, imageQuality: 75);
              if (picked != null) setState(() => _coverFile = File(picked.path));
            },
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            value: _districtConfirmed,
            onChanged: (v) => setState(() => _districtConfirmed = v ?? false),
            title: const Text('আমি নিশ্চিত যে এটি দক্ষিণ দিনাজপুর জেলার কবির সৃষ্টি।', style: TextStyle(fontSize: 13)),
          ),
          CheckboxListTile(
            value: _rightsConfirmed,
            onChanged: (v) => setState(() => _rightsConfirmed = v ?? false),
            title: Text(
              _uploaderType == 'self'
                  ? 'আমি নিশ্চিত করছি—এটি আমার নিজস্ব সৃষ্টি।'
                  : 'কবির অনুমতি সাপেক্ষে এটি সংযোজন করছি।',
              style: const TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'জমা হচ্ছে...' : 'পর্যালোচনার জন্য পাঠান'),
          ),
        ],
      ),
    );
  }
}
