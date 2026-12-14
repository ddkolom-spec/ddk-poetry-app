import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';

class ListenScreen extends StatefulWidget {
  const ListenScreen({super.key});

  @override
  State<ListenScreen> createState() => _ListenScreenState();
}

class _ListenScreenState extends State<ListenScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _all = [];
  List<Map<String, dynamic>> _filtered = [];
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.get('/home.php');
    if (!mounted) return;
    if (res['ok'] == true) {
      final list = ((res['recitations'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
      setState(() {
        _all = list;
        _filtered = list;
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  void _filter(String q) {
    final query = q.trim().toLowerCase();
    setState(() {
      _filtered = query.isEmpty
          ? _all
          : _all.where((r) {
              return (r['title'] ?? '').toString().toLowerCase().contains(query) ||
                  (r['poet_name'] ?? '').toString().toLowerCase().contains(query) ||
                  (r['performer_name'] ?? '').toString().toLowerCase().contains(query);
            }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('কবিতা শুনুন (আবৃত্তি)'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _filter,
              decoration: InputDecoration(
                hintText: 'কবিতা, কবি বা আবৃত্তিশিল্পীর নাম লিখুন...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _filtered.length,
                      itemBuilder: (context, idx) {
                        final r = _filtered[idx];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFF075B45),
                              child: const Icon(Icons.play_arrow, color: Colors.white),
                            ),
                            title: Text(r['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('কবি: ${r['poet_name']}\nকণ্ঠে: ${r['performer_name']}'),
                            isThreeLine: true,
                            trailing: Text('${r['listen_count'] ?? 0} বার'),
                            onTap: () => AudioPlayerService.instance.playItem(r, playlist: _filtered),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
