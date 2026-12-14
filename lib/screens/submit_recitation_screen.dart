import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SubmitRecitationScreen extends StatefulWidget {
  const SubmitRecitationScreen({super.key});

  @override
  State<SubmitRecitationScreen> createState() => _SubmitRecitationScreenState();
}

class _SubmitRecitationScreenState extends State<SubmitRecitationScreen> {
  final _titleCtrl = TextEditingController();
  final _poetNameCtrl = TextEditingController();
  final _performerCtrl = TextEditingController();
  String _performerType = 'self';
  bool _declared = true;
  File? _audioFile;
  String? _audioFileName;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final m = ApiService.currentMember;
    if (m != null) {
      if (m['identity_type'] == 'poet') {
        _performerType = 'self';
        _poetNameCtrl.text = (m['name'] ?? '').toString();
      } else {
        _performerType = 'other';
        _performerCtrl.text = (m['name'] ?? '').toString();
      }
    }
  }

  Future<void> _pickAudio() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (res != null && res.files.single.path != null) {
      setState(() {
        _audioFile = File(res.files.single.path!);
        _audioFileName = res.files.single.name;
      });
    }
  }

  Future<void> _submit() async {
    if (_audioFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('আবৃত্তির অডিও ফাইল নির্বাচন করুন।')));
      return;
    }
    setState(() => _busy = true);
    final res = await ApiService.postMultipart(
      '/recitation_submit.php',
      {
        'title': _titleCtrl.text.trim(),
        'poet_name': _poetNameCtrl.text.trim(),
        'performer_type': _performerType,
        'performer_name': _performerType == 'self' ? _poetNameCtrl.text.trim() : _performerCtrl.text.trim(),
        'declaration_confirmed': _declared ? '1' : '0',
      },
      file: _audioFile,
      fileField: 'audio',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
    if (res['ok'] == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('আবৃত্তি নিবেদন')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'কবিতার নাম (বাংলায়) *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _poetNameCtrl, decoration: const InputDecoration(labelText: 'কবির নাম (দক্ষিণ দিনাজপুর জেলা) *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _performerType,
            decoration: const InputDecoration(labelText: 'এই কবিতাটি কার কণ্ঠে? *', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'self', child: Text('কবি নিজে')),
              DropdownMenuItem(value: 'other', child: Text('অন্য আবৃত্তিশিল্পী')),
            ],
            onChanged: (v) => setState(() => _performerType = v ?? 'self'),
          ),
          if (_performerType == 'other') ...[
            const SizedBox(height: 12),
            TextField(controller: _performerCtrl, decoration: const InputDecoration(labelText: 'আবৃত্তিশিল্পীর নাম *', border: OutlineInputBorder())),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            icon: const Icon(Icons.audiotrack),
            label: Text(_audioFileName ?? 'আবৃত্তির অডিও ফাইল বাছুন (MP3/M4A/WAV) *'),
            onPressed: _pickAudio,
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: _declared,
            onChanged: (v) => setState(() => _declared = v ?? false),
            title: const Text('আমি নিশ্চিত করছি যে এটি দক্ষিণ দিনাজপুর জেলার কবির কবিতা।', style: TextStyle(fontSize: 13)),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'আপলোড হচ্ছে...' : 'কবিতাটি কণ্ঠে নিবেদন করুন'),
          ),
        ],
      ),
    );
  }
}
