import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class ProfileEditScreen extends StatefulWidget {
  final Map<String, dynamic> member;
  const ProfileEditScreen({super.key, required this.member});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late bool _isPoet;
  File? _photoFile;
  bool _busy = false;

  late TextEditingController _nameCtrl;
  late TextEditingController _mobileCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _addrCtrl;

  late TextEditingController _authorCtrl;
  late TextEditingController _penCtrl;
  late TextEditingController _yearCtrl;
  late TextEditingController _firstPoemCtrl;
  late TextEditingController _firstPubCtrl;
  late TextEditingController _inspiredCtrl;
  late TextEditingController _philosophyCtrl;
  late TextEditingController _favLinesCtrl;
  late TextEditingController _bioCtrl;

  @override
  void initState() {
    super.initState();
    final m = widget.member;
    final poet = m['poet'] as Map<String, dynamic>?;
    _isPoet = (m['identity_type'] == 'poet') && poet != null;

    _nameCtrl = TextEditingController(text: (m['name'] ?? '').toString());
    _mobileCtrl = TextEditingController(text: (m['mobile'] ?? '').toString());
    _emailCtrl = TextEditingController(text: (m['email'] ?? '').toString());
    _addrCtrl = TextEditingController(text: (m['address'] ?? '').toString());

    _authorCtrl = TextEditingController(text: (poet?['author_name'] ?? m['name'] ?? '').toString());
    _penCtrl = TextEditingController(text: (poet?['pen_name'] ?? '').toString());
    _yearCtrl = TextEditingController(text: (poet?['writing_started_year'] ?? '').toString());
    _firstPoemCtrl = TextEditingController(text: (poet?['first_poem'] ?? '').toString());
    _firstPubCtrl = TextEditingController(text: (poet?['first_publication'] ?? '').toString());
    _inspiredCtrl = TextEditingController(text: (poet?['inspired_by'] ?? '').toString());
    _philosophyCtrl = TextEditingController(text: (poet?['literary_philosophy'] ?? '').toString());
    _favLinesCtrl = TextEditingController(text: (poet?['favourite_lines'] ?? '').toString());
    _bioCtrl = TextEditingController(text: (poet?['short_bio'] ?? '').toString());
  }

  Future<void> _saveBasic() async {
    setState(() => _busy = true);
    final res = await ApiService.postMultipart(
      '/profile_update.php',
      {
        'action': 'member_basic',
        if (!_isPoet) 'name': _nameCtrl.text.trim(),
        if (!_isPoet) 'mobile': _mobileCtrl.text.trim(),
        if (!_isPoet) 'email': _emailCtrl.text.trim(),
        if (!_isPoet) 'address': _addrCtrl.text.trim(),
      },
      file: _photoFile,
      fileField: 'photo',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
  }

  Future<void> _savePoetDetails() async {
    setState(() => _busy = true);
    final res = await ApiService.postJson('/profile_update.php', {
      'action': 'poet_details',
      'author_name': _authorCtrl.text.trim(),
      'pen_name': _penCtrl.text.trim(),
      'writing_started_year': _yearCtrl.text.trim(),
      'first_poem': _firstPoemCtrl.text.trim(),
      'first_publication': _firstPubCtrl.text.trim(),
      'inspired_by': _inspiredCtrl.text.trim(),
      'literary_philosophy': _philosophyCtrl.text.trim(),
      'favourite_lines': _favLinesCtrl.text.trim(),
      'short_bio': _bioCtrl.text.trim(),
    });
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
    if (res['ok'] == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('প্রোফাইল সম্পাদনা')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('প্রোফাইল ছবি ও মৌলিক তথ্য', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            icon: const Icon(Icons.camera_alt),
            label: Text(_photoFile == null ? 'নতুন প্রোফাইল ছবি নির্বাচন করুন' : 'নতুন ছবি নির্বাচিত ✓'),
            onPressed: () async {
              final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
              if (picked != null) setState(() => _photoFile = File(picked.path));
            },
          ),
          if (!_isPoet) ...[
            const SizedBox(height: 10),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'নাম', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _mobileCtrl, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'ই-মেল', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _addrCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'ঠিকানা', border: OutlineInputBorder())),
          ],
          const SizedBox(height: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white),
            onPressed: _busy ? null : _saveBasic,
            child: const Text('ছবি / মৌলিক তথ্য সংরক্ষণ করুন'),
          ),
          if (_isPoet) ...[
            const Divider(height: 32),
            const Text('কবি পরিচিতি ও সাহিত্যজীবন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(controller: _authorCtrl, decoration: const InputDecoration(labelText: 'লেখক / কবি নাম', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _penCtrl, decoration: const InputDecoration(labelText: 'ছদ্মনাম (যদি থাকে)', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _yearCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'লেখালেখি শুরুর বছর', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _firstPoemCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'প্রথম কবিতা', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _firstPubCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'প্রথম প্রকাশনা', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _inspiredCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'লেখার অনুপ্রেরণা', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _philosophyCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'আমার কাছে কবিতা', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _favLinesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'আমার প্রিয় পঙক্তি', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: _bioCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'সংক্ষিপ্ত পরিচিতি', border: OutlineInputBorder())),
            const SizedBox(height: 14),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: _busy ? null : _savePoetDetails,
              child: const Text('কবি প্রোফাইল সংরক্ষণ করুন'),
            ),
          ],
        ],
      ),
    );
  }
}
