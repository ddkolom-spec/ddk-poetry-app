import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import 'auth_screen.dart';
import 'submit_poem_screen.dart';
import 'edit_poem_screen.dart';
import 'submit_recitation_screen.dart';
import 'profile_edit_screen.dart';
import 'poem_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  Map<String, dynamic>? _dash;
  final _msgCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (ApiService.isLoggedIn) {
      _loadDashboard();
    } else {
      _loading = false;
    }
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    final res = await ApiService.get('/dashboard.php');
    if (!mounted) return;
    if (res['ok'] == true) {
      if (res['member'] != null) {
        await ApiService.updateCachedMember(res['member'] as Map<String, dynamic>);
      }
      setState(() {
        _dash = res;
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ApiService.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('আমার পাতা')),
        body: AuthScreen(onAuthenticated: () => _loadDashboard()),
      );
    }

    if (_loading || _dash == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('আমার পাতা')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final member = (_dash!['member'] as Map<String, dynamic>?) ?? {};
    final poet = member['poet'] as Map<String, dynamic>?;
    final counts = (_dash!['counts'] as Map<String, dynamic>?) ?? {};
    final stats = (_dash!['poem_stats'] as Map<String, dynamic>?) ?? {};
    final myPoems = (_dash!['my_poems'] as List<dynamic>?) ?? [];
    final myRecs = (_dash!['my_recitations'] as List<dynamic>?) ?? [];
    final messages = (_dash!['messages'] as List<dynamic>?) ?? [];
    final isSuspended = member['status'] == 'suspended';

    return Scaffold(
      appBar: AppBar(
        title: const Text('আমার পাতা (Dashboard)'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadDashboard),
          IconButton(
            tooltip: 'লগআউট',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ApiService.clearSession();
              if (mounted) setState(() => _dash = null);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundImage: (member['photo_url'] ?? '').toString().isNotEmpty
                              ? NetworkImage(member['photo_url'])
                              : null,
                          child: (member['photo_url'] ?? '').toString().isEmpty
                              ? const Icon(Icons.person, size: 34)
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('স্বাগতম, ${member['name'] ?? ''}',
                                  style: GoogleFonts.notoSerifBengali(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF075B45))),
                              Text('${member['identity_label'] ?? ''} • ${member['member_code'] ?? ''}'),
                              if (poet != null) Text('কবি ID: ${poet['poet_code'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (poet != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('কবি প্রোফাইল সম্পূর্ণতা', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          Text('${poet['profile_completion'] ?? 10}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: ((poet['profile_completion'] ?? 10) as num).toDouble() / 100.0,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (!isSuspended)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFA6193C), foregroundColor: Colors.white),
                            icon: const Icon(Icons.edit_note, size: 18),
                            label: const Text('কবিতা পাঠান'),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const SubmitPoemScreen()),
                            ).then((_) => _loadDashboard()),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF91620F), foregroundColor: Colors.white),
                            icon: const Icon(Icons.mic, size: 18),
                            label: const Text('আবৃত্তি পাঠান'),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const SubmitRecitationScreen()),
                            ).then((_) => _loadDashboard()),
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.manage_accounts, size: 18),
                            label: const Text('প্রোফাইল সম্পাদনা'),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => ProfileEditScreen(member: member)),
                            ).then((_) => _loadDashboard()),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (poet != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statCol('মোট পড়া', '${stats['view'] ?? 0}'),
                      _statCol('ডাউনলোড', '${stats['download'] ?? 0}'),
                      _statCol('প্রিন্ট/PDF', '${stats['print'] ?? 0}'),
                      _statCol('প্রকাশিত', '${counts['published'] ?? 0}'),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text('আমার কবিতাগুলি (${myPoems.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (myPoems.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('এখনও কোনো কবিতা জমা দেওয়া হয়নি।')))
            else
              ...myPoems.map((mp) {
                final poem = mp as Map<String, dynamic>;
                final published = poem['status'] == 'published';
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: published
                                    ? () => Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) => PoemDetailScreen(poemId: poem['id'] as int)),
                                        )
                                    : null,
                                child: Text(poem['title'] ?? '',
                                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF075B45))),
                              ),
                            ),
                            Chip(
                              label: Text(poem['status_label'] ?? '', style: const TextStyle(fontSize: 11)),
                            ),
                          ],
                        ),
                        Text('${poem['category']} • ${poem['subcategory']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            OutlinedButton.icon(
                              icon: const Icon(Icons.edit, size: 16),
                              label: Text(poem['edit_pending'] == true ? 'সম্পাদনা অপেক্ষমাণ' : 'সম্পাদনা'),
                              onPressed: poem['edit_pending'] == true
                                  ? null
                                  : () => Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => EditPoemScreen(poem: poem)),
                                      ).then((_) => _loadDashboard()),
                            ),
                            const SizedBox(width: 8),
                            if (poem['delete_pending'] == true)
                              const Text('মুছে ফেলার অনুরোধ অপেক্ষমাণ', style: TextStyle(fontSize: 11, color: Colors.orange))
                            else
                              TextButton.icon(
                                icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                label: const Text('মুছে ফেলার অনুরোধ', style: TextStyle(color: Colors.red, fontSize: 12)),
                                onPressed: () => _askDelete(poem['id'] as int),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 16),
            if (myRecs.isNotEmpty) ...[
              Text('আমার পাঠানো আবৃত্তি (${myRecs.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...myRecs.map((mr) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.audiotrack, color: Color(0xFF075B45)),
                      title: Text(mr['title'] ?? ''),
                      subtitle: Text('কণ্ঠ: ${mr['performer_name'] ?? ''}'),
                      trailing: Chip(label: Text(mr['status_label'] ?? '', style: const TextStyle(fontSize: 11))),
                    ),
                  )),
              const SizedBox(height: 16),
            ],
            const Text('প্রশাসনের সাথে কথা বলুন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    ...messages.map((msg) {
                      final isAdmin = msg['sender_type'] == 'admin';
                      return Align(
                        alignment: isAdmin ? Alignment.centerLeft : Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isAdmin ? Colors.grey.shade200 : const Color(0xFF075B45).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(isAdmin ? 'প্রশাসন' : 'আপনি',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54)),
                              Text(msg['message'] ?? '', style: const TextStyle(color: Colors.black87)),
                            ],
                          ),
                        ),
                      );
                    }),
                    TextField(
                      controller: _msgCtrl,
                      decoration: const InputDecoration(hintText: 'আপনার বার্তা লিখুন...', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (_msgCtrl.text.trim().isEmpty) return;
                          await ApiService.postJson('/dashboard.php', {'action': 'send_message', 'message': _msgCtrl.text.trim()});
                          _msgCtrl.clear();
                          _loadDashboard();
                        },
                        child: const Text('বার্তা পাঠান'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCol(String label, String val) {
    return Column(
      children: [
        Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF075B45))),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Future<void> _askDelete(int poemId) async {
    String reasonType = 'duplicate';
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('কবিতা মুছে ফেলার অনুরোধ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: reasonType,
                items: const [
                  DropdownMenuItem(value: 'duplicate', child: Text('একই কবিতা (Duplicate)')),
                  DropdownMenuItem(value: 'accidental', child: Text('ভুল করে জমা হয়েছে')),
                  DropdownMenuItem(value: 'other', child: Text('অন্যান্য')),
                ],
                onChanged: (v) => setS(() => reasonType = v ?? 'duplicate'),
              ),
              const SizedBox(height: 10),
              TextField(controller: reasonCtrl, decoration: const InputDecoration(hintText: 'বিস্তারিত কারণ লিখুন')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('অনুরোধ পাঠান')),
          ],
        ),
      ),
    );
    if (ok == true) {
      final res = await ApiService.postJson('/poem_manage.php', {
        'action': 'delete_request',
        'poem_id': poemId,
        'reason_type': reasonType,
        'reason_text': reasonCtrl.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
        _loadDashboard();
      }
    }
  }
}
