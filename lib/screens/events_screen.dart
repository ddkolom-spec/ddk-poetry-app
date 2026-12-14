import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _events = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.get('/events.php');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res['ok'] == true) {
        _events = ((res['events'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('জেলার কণ্ঠে জেলার কবিতা ও আয়োজন'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: _events.length,
                itemBuilder: (context, idx) {
                  final ev = _events[idx];
                  final winners = (ev['winners'] as List<dynamic>?) ?? [];
                  final isOpen = ev['is_open'] == true;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Chip(
                                backgroundColor: isOpen ? Colors.green.shade100 : Colors.grey.shade200,
                                label: Text(isOpen ? 'অংশগ্রহণ চলছে' : 'পর্ব সমাপ্ত',
                                    style: TextStyle(color: isOpen ? Colors.green.shade900 : Colors.black87, fontSize: 12)),
                              ),
                              const Spacer(),
                              if ((ev['event_date'] ?? '').toString().isNotEmpty)
                                Text(ev['event_date'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(ev['title'] ?? '', style: GoogleFonts.notoSerifBengali(fontSize: 20, fontWeight: FontWeight.bold)),
                          if ((ev['description'] ?? '').toString().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(ev['description'], maxLines: 4, overflow: TextOverflow.ellipsis),
                          ],
                          if (winners.isNotEmpty) ...[
                            const Divider(height: 22),
                            const Text('বিজয়ী তালিকা:', style: TextStyle(fontWeight: FontWeight.bold)),
                            ...winners.map((w) => Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text('🏆 ${w['position_no']}ম স্থান: ${w['winner_name']}'),
                                )),
                          ],
                          const SizedBox(height: 12),
                          if (isOpen)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white),
                              icon: const Icon(Icons.how_to_reg),
                              label: const Text('আয়োজনে অংশগ্রহণ করুন'),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => EventApplyScreen(eventId: ev['id'] as int)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class EventApplyScreen extends StatefulWidget {
  final int eventId;
  const EventApplyScreen({super.key, required this.eventId});

  @override
  State<EventApplyScreen> createState() => _EventApplyScreenState();
}

class _EventApplyScreenState extends State<EventApplyScreen> {
  bool _loading = true;
  Map<String, dynamic>? _event;
  List<Map<String, dynamic>> _poems = [];
  List<Map<String, dynamic>> _myParts = [];

  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  String _gender = 'পুরুষ';
  String _block = 'বালুরঘাট';
  int? _selectedPoemId;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final m = ApiService.currentMember;
    if (m != null) {
      _nameCtrl.text = (m['name'] ?? '').toString();
      _mobileCtrl.text = (m['mobile'] ?? '').toString();
      _waCtrl.text = (m['whatsapp'] ?? '').toString();
      _addrCtrl.text = (m['address'] ?? '').toString();
      if ((m['block_name'] ?? '').toString().isNotEmpty) _block = m['block_name'];
    }
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.get('/events.php', {'id': '${widget.eventId}'});
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res['ok'] == true) {
        _event = res['event'] as Map<String, dynamic>?;
        _poems = ((res['poems'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
        _myParts = ((res['my_participants'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
      }
    });
  }

  Future<void> _submit() async {
    if (!ApiService.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('আগে "আমার পাতা" থেকে লগইন করুন।')));
      return;
    }
    if (_selectedPoemId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('একটি কবিতা নির্বাচন করুন।')));
      return;
    }
    setState(() => _submitting = true);
    final res = await ApiService.postJson('/events.php', {
      'action': 'apply',
      'event_id': widget.eventId,
      'full_name': _nameCtrl.text.trim(),
      'gender': _gender,
      'age': int.tryParse(_ageCtrl.text.trim()) ?? 0,
      'mobile': _mobileCtrl.text.trim(),
      'whatsapp': _waCtrl.text.trim(),
      'address': _addrCtrl.text.trim(),
      'block_name': _block,
      'poem_id': _selectedPoemId,
    });
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
    if (res['ok'] == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    final blocks = ['বালুরঘাট', 'হিলি', 'কুমারগঞ্জ', 'তপন', 'গঙ্গারামপুর', 'বংশীহারী', 'কুশমণ্ডী', 'হরিরামপুর'];
    final availablePoems = _poems.where((p) => p['is_claimed'] != true).toList();

    return Scaffold(
      appBar: AppBar(title: Text(_event?['title'] ?? 'অংশগ্রহণের আবেদন')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_myParts.isNotEmpty) ...[
            const Text('আপনার বর্তমান আবেদনসমূহ:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            ..._myParts.map((mp) => Card(
                  color: Colors.green.shade50,
                  child: ListTile(
                    title: Text(mp['full_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                    subtitle: Text('কবিতা: ${mp['poem_title'] ?? ''}\nঅবস্থা: ${mp['status']}', style: const TextStyle(color: Colors.black54)),
                    trailing: mp['status'] == 'pending'
                        ? TextButton(
                            onPressed: () async {
                              await ApiService.postJson('/events.php', {
                                'action': 'cancel_participant',
                                'event_id': widget.eventId,
                                'participant_id': mp['id'],
                              });
                              _load();
                            },
                            child: const Text('বাতিল', style: TextStyle(color: Colors.red)),
                          )
                        : null,
                  ),
                )),
            const Divider(height: 28),
          ],
          if (!ApiService.isLoggedIn)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('অংশগ্রহণের আবেদন জমা দিতে আগে "আমার পাতা" ট্যাব থেকে সদস্য হিসেবে লগইন করুন।'),
              ),
            )
          else ...[
            const Text('নতুন অংশগ্রহণের ফর্ম (সর্বাধিক ২টি আবেদন)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _selectedPoemId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'কবিতা নির্বাচন করুন *', border: OutlineInputBorder()),
              items: availablePoems
                  .map((p) => DropdownMenuItem<int>(
                        value: p['id'] as int,
                        child: Text('${p['title']} — ${p['poet_name']}', overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _selectedPoemId = v),
            ),
            const SizedBox(height: 12),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'অংশগ্রহণকারীর নাম *', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _gender,
                    decoration: const InputDecoration(labelText: 'লিঙ্গ *', border: OutlineInputBorder()),
                    items: ['পুরুষ', 'মহিলা', 'অন্যান্য'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                    onChanged: (v) => setState(() => _gender = v ?? 'পুরুষ'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'বয়স (বছর) *', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(controller: _mobileCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর *', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _waCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'WhatsApp নম্বর *', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: blocks.contains(_block) ? _block : blocks.first,
              decoration: const InputDecoration(labelText: 'ব্লক *', border: OutlineInputBorder()),
              items: blocks.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
              onChanged: (v) => setState(() => _block = v ?? blocks.first),
            ),
            const SizedBox(height: 12),
            TextField(controller: _addrCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'ঠিকানা *', border: OutlineInputBorder())),
            const SizedBox(height: 18),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF075B45),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'জমা হচ্ছে...' : 'আবেদন জমা দিন'),
            ),
          ],
        ],
      ),
    );
  }
}
