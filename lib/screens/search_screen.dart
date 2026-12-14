import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/bookmark_service.dart';
import 'poem_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _qCtrl = TextEditingController();
  String _selectedCat = '';
  List<String> _categories = [];
  List<Map<String, dynamic>> _results = [];
  List<Map<String, dynamic>> _bookmarks = [];
  bool _loading = false;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initData();
  }

  Future<void> _initData() async {
    await _loadBookmarks();
    final home = await ApiService.get('/home.php');
    if (home['ok'] == true && mounted) {
      setState(() {
        _categories = ((home['categories'] as List<dynamic>?) ?? []).map((e) => e.toString()).toList();
      });
    }
    await _search();
  }

  Future<void> _loadBookmarks() async {
    final list = await BookmarkService.getAll();
    if (mounted) setState(() => _bookmarks = list);
  }

  Future<void> _search() async {
    setState(() => _loading = true);
    final res = await ApiService.get('/poems.php', {
      if (_qCtrl.text.trim().isNotEmpty) 'q': _qCtrl.text.trim(),
      if (_selectedCat.isNotEmpty) 'category': _selectedCat,
      'limit': '40',
    });
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res['ok'] == true) {
        _total = (res['total'] as int?) ?? 0;
        _results = ((res['poems'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('কবিতা খুঁজুন ও অফলাইন বুকমার্ক'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.amberAccent,
          onTap: (i) {
            if (i == 1) _loadBookmarks();
          },
          tabs: const [
            Tab(icon: Icon(Icons.search), text: 'সব কবিতা খুঁজুন'),
            Tab(icon: Icon(Icons.bookmark), text: 'অফলাইন বুকমার্ক'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: _qCtrl,
                      decoration: InputDecoration(
                        hintText: 'কবিতার নাম, কবির নাম বা পঙক্তি লিখুন...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _qCtrl.clear();
                            _search();
                          },
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onSubmitted: (_) => _search(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedCat,
                            isExpanded: true,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            items: [
                              const DropdownMenuItem(value: '', child: Text('সব বিভাগ')),
                              ..._categories.map((c) => DropdownMenuItem(value: c, child: Text(c))),
                            ],
                            onChanged: (v) {
                              setState(() => _selectedCat = v ?? '');
                              _search();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF075B45),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          ),
                          onPressed: _search,
                          child: const Text('খুঁজুন'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('মোট $_total টি কবিতা পাওয়া গেছে', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _results.length,
                        itemBuilder: (context, idx) {
                          final p = _results[idx];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(p['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('কবি: ${p['poet_name']} • ${p['category']}'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => PoemDetailScreen(poemId: p['id'] as int)),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          _bookmarks.isEmpty
              ? const Center(child: Text('এখনও কোনো কবিতা অফলাইন পড়ার জন্য সেভ করা হয়নি।'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _bookmarks.length,
                  itemBuilder: (context, idx) {
                    final b = _bookmarks[idx];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.bookmark, color: Color(0xFFA6193C)),
                        title: Text(b['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('কবি: ${b['poet_name']} (অফলাইন সংরক্ষিত)'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PoemDetailScreen(poemId: b['id'] as int, offlineFallback: b),
                          ),
                        ).then((_) => _loadBookmarks()),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
