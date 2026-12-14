import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class EditPoemScreen extends StatefulWidget {
  final Map<String, dynamic> poem;
  const EditPoemScreen({super.key, required this.poem});

  @override
  State<EditPoemScreen> createState() => _EditPoemScreenState();
}

class _EditPoemScreenState extends State<EditPoemScreen> {
  late TextEditingController _titleCtrl;
  late TextEditingController _textCtrl;
  late TextEditingController _pubInfoCtrl;
  String _category = '';
  String _subcategory = '';
  List<String> _categories = [];
  List<String> _subcategories = [];
  File? _newCover;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: (widget.poem['title'] ?? '').toString());
    _textCtrl = TextEditingController(text: (widget.poem['poem_text'] ?? '').toString());
    _pubInfoCtrl = TextEditingController(text: (widget.poem['publication_info'] ?? '').toString());
    _category = (widget.poem['category'] ?? '').toString();
    _subcategory = (widget.poem['subcategory'] ?? '').toString();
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
        if (!cats.contains(_category) && cats.isNotEmpty) _category = cats.first;
        if (!subs.contains(_subcategory) && subs.isNotEmpty) _subcategory = subs.first;
      });
    }
  }

  Future<void> _submitEdit() async {
    setState(() => _busy = true);
    final res = await ApiService.postMultipart(
      '/poem_manage.php',
      {
        'action': 'edit_request',
        'poem_id': '${widget.poem['id']}',
        'title': _titleCtrl.text.trim(),
        'poem_text': _textCtrl.text.trim(),
        'category': _category,
        'subcategory': _subcategory,
        'publication_info': _pubInfoCtrl.text.trim(),
      },
      file: _newCover,
      fileField: 'cover_image',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
    if (res['ok'] == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('কবিতা সম্পাদনা অনুরোধ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'পরিবর্তনগুলো প্রশাসনের অনুমোদনের পর মূল কবিতায় যুক্ত হবে।',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'কবিতার নাম *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          if (_categories.isNotEmpty)
            DropdownButtonFormField<String>(
              value: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'বিভাগ *', border: OutlineInputBorder()),
              items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v ?? ''),
            ),
          const SizedBox(height: 12),
          if (_subcategories.isNotEmpty)
            DropdownButtonFormField<String>(
              value: _subcategory,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'উপ-বিভাগ *', border: OutlineInputBorder()),
              items: _subcategories.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => _subcategory = v ?? ''),
            ),
          const SizedBox(height: 12),
          TextField(controller: _textCtrl, maxLines: 14, decoration: const InputDecoration(labelText: 'সম্পূর্ণ কবিতা *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _pubInfoCtrl, decoration: const InputDecoration(labelText: 'প্রকাশনা তথ্য', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.image),
            label: Text(_newCover == null ? 'নতুন প্রতীকী ছবি দিন (ঐচ্ছিক)' : 'নতুন ছবি নির্বাচিত ✓'),
            onPressed: () async {
              final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, imageQuality: 75);
              if (picked != null) setState(() => _newCover = File(picked.path));
            },
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _busy ? null : _submitEdit,
            child: Text(_busy ? 'পাঠানো হচ্ছে...' : 'পরিবর্তনগুলো অনুমোদনের জন্য পাঠান'),
          ),
        ],
      ),
    );
  }
}
