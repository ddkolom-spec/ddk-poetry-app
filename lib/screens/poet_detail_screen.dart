import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';
import 'poem_detail_screen.dart';

class PoetDetailScreen extends StatefulWidget {
  final int poetId;
  const PoetDetailScreen({super.key, required this.poetId});

  @override
  State<PoetDetailScreen> createState() => _PoetDetailScreenState();
}

class _PoetDetailScreenState extends State<PoetDetailScreen> {
  bool _loading = true;
  Map<String, dynamic>? _poet;
  List<Map<String, dynamic>> _poems = [];
  List<Map<String, dynamic>> _recitations = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await ApiService.get('/poet_detail.php', {'id': '${widget.poetId}'});
    if (!mounted) return;
    if (res['ok'] == true) {
      setState(() {
        _poet = res['poet'] as Map<String, dynamic>?;
        _poems = ((res['poems'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
        _recitations = ((res['recitations'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    if (_poet == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('কবি প্রোফাইল পাওয়া যায়নি।')));

    final p = _poet!;
    return Scaffold(
      appBar: AppBar(title: Text(p['full_name'] ?? 'কবি পরিচিতি')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 42,
                backgroundImage: (p['profile_photo'] ?? '').toString().isNotEmpty ? NetworkImage(p['profile_photo']) : null,
                child: (p['profile_photo'] ?? '').toString().isEmpty ? const Text('ক', style: TextStyle(fontSize: 28)) : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p['full_name'] ?? '', style: GoogleFonts.notoSerifBengali(fontSize: 22, fontWeight: FontWeight.bold)),
                    Text('কবি ID: ${p['poet_code'] ?? ''} • ${p['block_name'] ?? ''}'),
                    if ((p['pen_name'] ?? '').toString().isNotEmpty) Text('ছদ্মনাম: ${p['pen_name']}'),
                  ],
                ),
              ),
            ],
          ),
          if ((p['short_bio'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(p['short_bio'], style: const TextStyle(height: 1.7)),
          ],
          const Divider(height: 28),
          Text('প্রকাশিত কবিতা (${_poems.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ..._poems.map((pm) => Card(
                child: ListTile(
                  title: Text(pm['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${pm['category']} • ${pm['subcategory']}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => PoemDetailScreen(poemId: pm['id'] as int)),
                  ),
                ),
              )),
          if (_recitations.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('কবির কবিতার আবৃত্তি (${_recitations.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._recitations.map((r) => Card(
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFF075B45), child: Icon(Icons.play_arrow, color: Colors.white)),
                    title: Text(r['title'] ?? ''),
                    subtitle: Text('কণ্ঠে: ${r['performer_name']}'),
                    onTap: () => AudioPlayerService.instance.playItem(r, playlist: _recitations),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
