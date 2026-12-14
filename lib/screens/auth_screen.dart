import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class AuthScreen extends StatefulWidget {
  final VoidCallback onAuthenticated;
  const AuthScreen({super.key, required this.onAuthenticated});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  String _step = 'phone';
  bool _busy = false;
  String? _infoMessage;

  final _waCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _pin2Ctrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  String _identityType = 'poet';
  final _nameCtrl = TextEditingController();
  final _pubNameCtrl = TextEditingController();
  String _gender = 'পুরুষ';
  final _ageCtrl = TextEditingController();
  final _birthDateCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  String _block = 'বালুরঘাট';
  File? _photoFile;

  final _appealCtrl = TextEditingController();

  Future<void> _lookupWhatsapp() async {
    final wa = _waCtrl.text.trim();
    if (wa.length < 10) {
      _showMsg('১০ সংখ্যার সঠিক WhatsApp নম্বর দিন।');
      return;
    }
    setState(() => _busy = true);
    final res = await ApiService.postJson('/auth.php', {'action': 'lookup_whatsapp', 'whatsapp': wa});
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['ok'] == true) {
      setState(() {
        _step = res['next'] ?? 'register';
        _infoMessage = res['message'];
        _mobileCtrl.text = wa;
      });
    } else {
      _showMsg(res['message'] ?? 'ত্রুটি হয়েছে');
    }
  }

  Future<void> _loginPin() async {
    setState(() => _busy = true);
    final res = await ApiService.postJson('/auth.php', {
      'action': 'login_pin',
      'whatsapp': _waCtrl.text.trim(),
      'pin': _pinCtrl.text.trim(),
      'device_name': 'Android App',
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['ok'] == true && res['token'] != null) {
      await ApiService.saveSession(res['token'], res['member'] as Map<String, dynamic>);
      widget.onAuthenticated();
    } else {
      _showMsg(res['message'] ?? 'লগইন ব্যর্থ হয়েছে');
    }
  }

  Future<void> _register() async {
    setState(() => _busy = true);
    final res = await ApiService.postMultipart(
      '/auth.php',
      {
        'action': 'register',
        'whatsapp': _waCtrl.text.trim(),
        'identity_type': _identityType,
        'name': _nameCtrl.text.trim(),
        'publication_name': _pubNameCtrl.text.trim(),
        'gender': _gender,
        'age': _ageCtrl.text.trim(),
        'birth_date': _birthDateCtrl.text.trim(),
        'mobile': _mobileCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'block_name': _block,
      },
      file: _photoFile,
      fileField: 'photo',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['ok'] == true) {
      setState(() {
        _step = res['next'] ?? 'verification_pending';
        _infoMessage = res['message'];
      });
    } else {
      _showMsg(res['message'] ?? 'নিবন্ধন সম্পন্ন করা যায়নি');
    }
  }

  Future<void> _verifyCode() async {
    setState(() => _busy = true);
    final res = await ApiService.postJson('/auth.php', {
      'action': 'verify_code',
      'whatsapp': _waCtrl.text.trim(),
      'code': _codeCtrl.text.trim(),
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['ok'] == true) {
      setState(() {
        _step = res['next'] ?? 'set_pin';
        _infoMessage = res['message'];
      });
    } else {
      _showMsg(res['message'] ?? 'কোড যাচাই ব্যর্থ');
    }
  }

  Future<void> _setPin() async {
    setState(() => _busy = true);
    final res = await ApiService.postJson('/auth.php', {
      'action': 'set_pin',
      'whatsapp': _waCtrl.text.trim(),
      'pin': _pinCtrl.text.trim(),
      'pin2': _pin2Ctrl.text.trim(),
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['ok'] == true && res['token'] != null) {
      await ApiService.saveSession(res['token'], res['member'] as Map<String, dynamic>);
      widget.onAuthenticated();
    } else {
      _showMsg(res['message'] ?? 'PIN সেট করা যায়নি');
    }
  }

  void _showMsg(String m) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final blocks = ['বালুরঘাট', 'হিলি', 'কুমারগঞ্জ', 'তপন', 'গঙ্গারামপুর', 'বংশীহারী', 'কুশমণ্ডী', 'হরিরামপুর'];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: Image.asset(ApiService.logoAsset, width: 96, height: 96, fit: BoxFit.contain),
        ),
        const SizedBox(height: 10),
        const Text(
          'দক্ষিণ দিনাজপুরের কবিতা — সদস্য পাতা',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF075B45)),
        ),
        const SizedBox(height: 6),
        const Text(
          'কবিতা ও আবৃত্তি জমা দেওয়া, এডিট করা এবং অনুষ্ঠানে অংশগ্রহণের জন্য সদস্য অ্যাকাউন্টে প্রবেশ করুন।',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 22),

        if (_infoMessage != null && _infoMessage!.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(12)),
            child: Text(_infoMessage!, style: const TextStyle(color: Colors.black87)),
          ),

        if (_step == 'phone') ...[
          TextField(
            controller: _waCtrl,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            decoration: const InputDecoration(
              labelText: 'আপনার ১০ সংখ্যার WhatsApp নম্বর *',
              prefixIcon: Icon(Icons.phone_android),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _busy ? null : _lookupWhatsapp,
            child: Text(_busy ? 'যাচাই হচ্ছে...' : 'এগিয়ে চলুন →'),
          ),
        ],

        if (_step == 'login_pin') ...[
          Text('WhatsApp নম্বর: ${_waCtrl.text}', style: const TextStyle(fontWeight: FontWeight.bold)),
          TextButton(onPressed: () => setState(() => _step = 'phone'), child: const Text('নম্বর পরিবর্তন করুন')),
          const SizedBox(height: 8),
          TextField(
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 3,
            decoration: const InputDecoration(labelText: '৩ সংখ্যার PIN লিখুন *', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _busy ? null : _loginPin,
            child: Text(_busy ? 'প্রবেশ হচ্ছে...' : 'প্রবেশ করুন'),
          ),
        ],

        if (_step == 'register') ...[
          const Text('নতুন সদস্য নিবন্ধন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _identityType,
            decoration: const InputDecoration(labelText: 'আপনার পরিচয় *', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'poet', child: Text('কবি')),
              DropdownMenuItem(value: 'recitation_artist', child: Text('আবৃত্তিশিল্পী')),
              DropdownMenuItem(value: 'editor', child: Text('পত্রিকা সম্পাদক')),
              DropdownMenuItem(value: 'reader', child: Text('কবিতাপ্রেমী পাঠক')),
            ],
            onChanged: (v) => setState(() => _identityType = v ?? 'poet'),
          ),
          const SizedBox(height: 12),
          if (_identityType == 'editor') ...[
            TextField(controller: _pubNameCtrl, decoration: const InputDecoration(labelText: 'পত্রিকার নাম *', border: OutlineInputBorder())),
            const SizedBox(height: 12),
          ],
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'পূর্ণ নাম (বাংলায়) *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _gender,
            decoration: const InputDecoration(labelText: 'লিঙ্গ *', border: OutlineInputBorder()),
            items: ['পুরুষ', 'নারী', 'অন্যান্য'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
            onChanged: (v) => setState(() => _gender = v ?? 'পুরুষ'),
          ),
          const SizedBox(height: 12),
          if (_identityType == 'poet')
            TextField(
              controller: _birthDateCtrl,
              decoration: const InputDecoration(labelText: 'জন্মতারিখ (YYYY-MM-DD, যেমন 1985-10-20) *', border: OutlineInputBorder()),
            )
          else
            TextField(
              controller: _ageCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'বয়স *', border: OutlineInputBorder()),
            ),
          const SizedBox(height: 12),
          TextField(controller: _mobileCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _block,
            decoration: const InputDecoration(labelText: 'ব্লক (দক্ষিণ দিনাজপুর) *', border: OutlineInputBorder()),
            items: blocks.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
            onChanged: (v) => setState(() => _block = v ?? blocks.first),
          ),
          const SizedBox(height: 12),
          TextField(controller: _addressCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'ঠিকানা *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.photo_camera),
            label: Text(_photoFile == null ? 'প্রোফাইল ছবি নির্বাচন করুন' : 'ছবি নির্বাচিত হয়েছে ✓'),
            onPressed: () async {
              final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
              if (picked != null) setState(() => _photoFile = File(picked.path));
            },
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _busy ? null : _register,
            child: Text(_busy ? 'জমা হচ্ছে...' : 'নিবন্ধন সম্পন্ন করুন'),
          ),
        ],

        if (_step == 'verification_pending' || _step == 'verify_code') ...[
          const Text('৬ সংখ্যার Verification Code যাচাই', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(
            controller: _codeCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(labelText: 'WhatsApp-এ পাওয়া ৬ সংখ্যার Code *', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _busy ? null : _verifyCode,
            child: const Text('যাচাই করুন →'),
          ),
          TextButton(
            onPressed: () async {
              final r = await ApiService.postJson('/auth.php', {'action': 'request_resend_code', 'whatsapp': _waCtrl.text.trim()});
              _showMsg(r['message'] ?? '');
            },
            child: const Text('Verification Code আবার পাঠানোর অনুরোধ করুন'),
          ),
        ],

        if (_step == 'set_pin') ...[
          const Text('আপনার ৩ সংখ্যার নতুন PIN তৈরি করুন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(controller: _pinCtrl, keyboardType: TextInputType.number, obscureText: true, maxLength: 3, decoration: const InputDecoration(labelText: '৩ সংখ্যার PIN *', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _pin2Ctrl, keyboardType: TextInputType.number, obscureText: true, maxLength: 3, decoration: const InputDecoration(labelText: 'PIN পুনরায় লিখুন *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _busy ? null : _setPin,
            child: const Text('PIN সংরক্ষণ করে প্রবেশ করুন'),
          ),
        ],

        if (_step == 'account_appeal') ...[
          const Text('পুনরায় সদস্যপদের আবেদন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(controller: _appealCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'আপনার আবেদন বাংলায় লিখুন *', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () async {
              final r = await ApiService.postJson('/auth.php', {
                'action': 'appeal',
                'whatsapp': _waCtrl.text.trim(),
                'reason': _appealCtrl.text.trim(),
              });
              _showMsg(r['message'] ?? '');
            },
            child: const Text('আবেদন পাঠান'),
          ),
        ],
      ],
    );
  }
}
