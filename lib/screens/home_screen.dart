import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import '../main.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';
import 'poem_detail_screen.dart';
import 'poet_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};
  Timer? _refreshTimer;
  bool _popupShowing = false;

  @override
  void initState() {
    super.initState();
    _loadHome();
    // Auto-refresh live counters every 25 seconds (silent = true, so pop-up won't interrupt reading)
    _refreshTimer = Timer.periodic(const Duration(seconds: 25), (_) => _loadHome(silent: true));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadHome({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    final res = await ApiService.get('/home.php');
    if (!mounted) return;
    if (res['ok'] == true) {
      final special = res['special_event'] as Map<String, dynamic>?;
      setState(() {
        _data = res;
        _error = null;
        _loading = false;
      });
      // Show Special Day / Occasion Pop-up on app startup AND whenever user refreshes!
      if (!silent && special != null && !_popupShowing) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showSpecialEventPopup(special);
        });
      }
    } else if (!silent) {
      setState(() {
        _error = res['message'] ?? 'তথ্য লোড করা যায়নি';
        _loading = false;
      });
    }
  }

  Future<void> _showSpecialEventPopup(Map<String, dynamic> event) async {
    if (_popupShowing) return;
    _popupShowing = true;

    final int totalSeconds = (event['display_seconds'] as int?) ?? 5;
    int remaining = totalSeconds;
    Timer? countdownTimer;
    AudioPlayer? popupAudio;
    bool dialogClosed = false;

    final String audioUrl = (event['audio_url'] ?? '').toString();
    if (audioUrl.isNotEmpty && !AudioPlayerService.instance.isPlaying) {
      try {
        popupAudio = AudioPlayer();
        await popupAudio.setUrl(audioUrl);
        popupAudio.play();
      } catch (_) {}
    }

    if (!mounted) {
      await popupAudio?.dispose();
      _popupShowing = false;
      return;
    }

    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'বিশেষ দিবস',
      barrierColor: Colors.black.withOpacity(0.72),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, anim1, anim2) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            countdownTimer ??= Timer.periodic(const Duration(seconds: 1), (t) {
              if (remaining <= 1) {
                t.cancel();
                if (!dialogClosed && Navigator.of(dialogCtx).canPop()) {
                  dialogClosed = true;
                  Navigator.of(dialogCtx).pop();
                }
              } else {
                setDialogState(() => remaining--);
              }
            });

            final bool isEmergency = event['emergency'] == true;
            final String mediaType = (event['media_type'] ?? 'image').toString();
            final String mediaUrl = (event['media_url'] ?? '').toString();

            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: MediaQuery.of(dialogCtx).size.width * 0.90,
                  constraints: const BoxConstraints(maxWidth: 420),
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFFEFA), Color(0xFFFFF8EC), Color(0xFFF3E6CE)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isEmergency ? const Color(0xFFA6193C) : const Color(0xFFD5BD83),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.35),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Top Row: Category Badge + Close Button
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: isEmergency ? const Color(0xFFA6193C) : const Color(0xFF075B45),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                (event['category'] ?? '').toString().isNotEmpty
                                    ? event['category']
                                    : (isEmergency ? 'জরুরি ঘোষণা' : 'বিশেষ স্মরণ'),
                                style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const Spacer(),
                            InkWell(
                              onTap: () {
                                if (!dialogClosed && Navigator.of(dialogCtx).canPop()) {
                                  dialogClosed = true;
                                  Navigator.of(dialogCtx).pop();
                                }
                              },
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFFE2D5B9)),
                                ),
                                child: const Icon(Icons.close, size: 20, color: Color(0xFF5C4634)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Event Image or Video Card
                        if (mediaUrl.isNotEmpty && mediaType == 'image')
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.network(
                              mediaUrl,
                              width: double.infinity,
                              height: 210,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                            ),
                          )
                        else if (mediaUrl.isNotEmpty && mediaType == 'video')
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF075B45).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFF075B45).withOpacity(0.3)),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.play_circle_fill, size: 48, color: Color(0xFFA6193C)),
                                const SizedBox(height: 6),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFA6193C),
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.videocam, size: 18),
                                  label: const Text('বিশেষ ভিডিওটি দেখুন'),
                                  onPressed: () => launchUrl(Uri.parse(mediaUrl), mode: LaunchMode.externalApplication),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 14),

                        // Event Title
                        Text(
                          event['title'] ?? '',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.notoSerifBengali(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF7B2D35),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Event Message
                        if ((event['message'] ?? '').toString().isNotEmpty)
                          Text(
                            event['message'] ?? '',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.notoSansBengali(
                              fontSize: 14.5,
                              height: 1.75,
                              color: const Color(0xFF42382E),
                            ),
                          ),
                        const SizedBox(height: 14),

                        // Auto-close Countdown Indicator
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF075B45),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '✦ এই বার্তাটি $remaining সেকেন্ড পর নিজে থেকেই বন্ধ হবে ✦',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFFFFF8E9), fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(CurvedAnimation(parent: anim1, curve: Curves.easeOut)),
            child: child,
          ),
        );
      },
    );

    dialogClosed = true;
    countdownTimer?.cancel();
    await popupAudio?.stop();
    await popupAudio?.dispose();
    _popupShowing = false;
  }

  @override
  Widget build(BuildContext context) {
    final stats = (_data['stats'] as Map<String, dynamic>?) ?? {};
    final specialEvent = _data['special_event'] as Map<String, dynamic>?;
    final weekly = _data['weekly_poem'] as Map<String, dynamic>?;
    final newPoems = (_data['new_poems'] as List<dynamic>?) ?? [];
    final poets = (_data['poets'] as List<dynamic>?) ?? [];
    final reciters = (_data['reciters'] as List<dynamic>?) ?? [];
    final recitations = (_data['recitations'] as List<dynamic>?) ?? [];
    final news = (_data['news'] as List<dynamic>?) ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF7),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Image.asset(ApiService.logoAsset, fit: BoxFit.contain),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('দক্ষিণ দিনাজপুরের কবিতা',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.notoSerifBengali(fontWeight: FontWeight.bold, fontSize: 17)),
                  const Text('দক্ষিণ দিনাজপুরের কলম', style: TextStyle(fontSize: 11, color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'ডার্ক / লাইট মোড',
            icon: Icon(DDKPoetryApp.of(context)?.isDarkMode == true ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => DDKPoetryApp.of(context)?.toggleDarkMode(),
          ),
          IconButton(
            tooltip: 'রিফ্রেশ',
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadHome(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(onPressed: _loadHome, child: const Text('আবার চেষ্টা করুন')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadHome,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      // Optional quick-reopen strip if an active Special Event is running
                      if (specialEvent != null) ...[
                        InkWell(
                          onTap: () => _showSpecialEventPopup(specialEvent),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF075B45), Color(0xFF0D7257)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFD5BD83)),
                            ),
                            child: Row(
                              children: [
                                const Text('✦', style: TextStyle(color: Color(0xFFF5D78B), fontSize: 16)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    specialEvent['title'] ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                                  ),
                                ),
                                const Icon(Icons.open_in_new, color: Colors.white70, size: 16),
                              ],
                            ),
                          ),
                        ),
                      ],

                      _buildStatsGrid(stats),
                      const SizedBox(height: 18),
                      if (weekly != null) ...[
                        _buildWeeklyPoemCard(weekly),
                        const SizedBox(height: 20),
                      ],
                      _sectionHeader('সদ্য সংযোজিত', 'নতুন কবিতা', Icons.auto_stories),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 175,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: newPoems.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (context, idx) {
                            final p = newPoems[idx] as Map<String, dynamic>;
                            return _buildNewPoemCard(p);
                          },
                        ),
                      ),
                      const SizedBox(height: 22),
                      _sectionHeader('পরিচিত মুখ', 'আমাদের কবিরা', Icons.edit_note),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 126,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: poets.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (context, idx) {
                            final poet = poets[idx] as Map<String, dynamic>;
                            return _buildPoetBubble(poet);
                          },
                        ),
                      ),
                      const SizedBox(height: 22),
                      if (recitations.isNotEmpty) ...[
                        _sectionHeader('শব্দে কবিতা', 'সাম্প্রতিক আবৃত্তি', Icons.headphones),
                        const SizedBox(height: 10),
                        ...recitations.take(5).map((r) {
                          final rec = r as Map<String, dynamic>;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFF075B45),
                                child: const Icon(Icons.play_arrow, color: Colors.white),
                              ),
                              title: Text(rec['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('কবি: ${rec['poet_name']} • কণ্ঠে: ${rec['performer_name']}'),
                              trailing: Text('${rec['listen_count'] ?? 0} বার'),
                              onTap: () => AudioPlayerService.instance.playItem(
                                rec,
                                playlist: recitations.cast<Map<String, dynamic>>(),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 16),
                      ],
                      if (reciters.isNotEmpty) ...[
                        _sectionHeader('কণ্ঠশিল্পী', 'আমাদের আবৃত্তি শিল্পীরা', Icons.mic),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 112,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: reciters.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, idx) {
                              final rc = reciters[idx] as Map<String, dynamic>;
                              return SizedBox(
                                width: 84,
                                child: Column(
                                  children: [
                                    CircleAvatar(
                                      radius: 32,
                                      backgroundImage: (rc['photo_url'] ?? '').toString().isNotEmpty
                                          ? NetworkImage(rc['photo_url'])
                                          : null,
                                      child: (rc['photo_url'] ?? '').toString().isEmpty
                                          ? const Icon(Icons.person)
                                          : null,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      rc['name'] ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (news.isNotEmpty) ...[
                        _sectionHeader('খবরাখবর', 'সাহিত্য সংবাদ', Icons.newspaper),
                        const SizedBox(height: 10),
                        ...news.take(4).map((n) {
                          final item = n as Map<String, dynamic>;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(item['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(item['excerpt'] ?? item['category'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatsGrid(Map<String, dynamic> stats) {
    final items = [
      {'label': 'মোট কবিতা', 'value': '${stats['poems'] ?? 0}', 'icon': Icons.menu_book, 'color': const Color(0xFF075B45)},
      {'label': 'কবির সৃষ্টি', 'value': '${stats['poets'] ?? 0}', 'icon': Icons.brush, 'color': const Color(0xFF8E6426)},
      {'label': 'পাঠক-শ্রোতা', 'value': '${stats['readers'] ?? 0}', 'icon': Icons.groups, 'color': const Color(0xFFA6193C)},
      {'label': 'এখন সক্রিয়', 'value': '${stats['active'] ?? 1} জন', 'icon': Icons.circle, 'color': Colors.green.shade700},
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.35,
      ),
      itemBuilder: (context, i) {
        final it = items[i];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFC99543).withOpacity(0.35)),
          ),
          child: Row(
            children: [
              Icon(it['icon'] as IconData, color: it['color'] as Color, size: i == 3 ? 14 : 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(it['value'] as String,
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: it['color'] as Color)),
                    Text(it['label'] as String, style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWeeklyPoemCard(Map<String, dynamic> weekly) {
    final voters = (weekly['voters'] as List<dynamic>?) ?? [];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: Theme.of(context).brightness == Brightness.dark
              ? [const Color(0xFF1A2923), const Color(0xFF231D22)]
              : [const Color(0xFFFFF8E9), const Color(0xFFF6E9D2)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC99543), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFA6193C), borderRadius: BorderRadius.circular(20)),
                child: const Text('এই সপ্তাহের কবিতা', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
              const Spacer(),
              if ((weekly['nomination_count'] ?? 0) > 0)
                InkWell(
                  onTap: voters.isEmpty
                      ? null
                      : () => showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('যাঁদের মনোনয়নে নির্বাচিত'),
                              content: SizedBox(
                                width: double.maxFinite,
                                child: ListView(
                                  shrinkWrap: true,
                                  children: voters.map((v) => ListTile(dense: true, title: Text('♥ $v'))).toList(),
                                ),
                              ),
                              actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('বন্ধ করুন'))],
                            ),
                          ),
                  child: Chip(
                    label: Text('♥ ${weekly['nomination_count']} জন পাঠকের মনোনয়ন', style: const TextStyle(fontSize: 11)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            weekly['title'] ?? '',
            style: GoogleFonts.notoSerifBengali(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF075B45)),
          ),
          const SizedBox(height: 4),
          Text('কবি: ${weekly['poet_name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
          const Divider(height: 20),
          Text(
            weekly['poem_text'] ?? '',
            maxLines: 10,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.notoSerifBengali(fontSize: 15, height: 1.75),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white),
                icon: const Icon(Icons.menu_book, size: 18),
                label: const Text('সম্পূর্ণ কবিতা ও শেয়ার কার্ড'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => PoemDetailScreen(poemId: weekly['id'] as int)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNewPoemCard(Map<String, dynamic> p) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PoemDetailScreen(poemId: p['id'] as int)),
      ),
      child: Container(
        width: 165,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.brown.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: (p['cover_url'] ?? '').toString().isNotEmpty
                    ? Image.network(p['cover_url'], width: double.infinity, fit: BoxFit.cover)
                    : Container(
                        color: const Color(0xFFE8F2E9),
                        alignment: Alignment.center,
                        child: const Text('✒', style: TextStyle(fontSize: 32, color: Color(0xFF075B45))),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(p['title'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(p['poet_name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildPoetBubble(Map<String, dynamic> poet) {
    final deceased = poet['life_status'] == 'deceased';
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PoetDetailScreen(poetId: poet['id'] as int)),
      ),
      child: SizedBox(
        width: 90,
        child: Column(
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: const Color(0xFFE8F2E9),
              backgroundImage: (poet['profile_photo'] ?? '').toString().isNotEmpty
                  ? NetworkImage(poet['profile_photo'])
                  : null,
              child: (poet['profile_photo'] ?? '').toString().isEmpty
                  ? const Text('ক', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))
                  : null,
            ),
            const SizedBox(height: 6),
            Text(
              '${deceased ? '৺ ' : ''}${poet['full_name'] ?? ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String kicker, String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF075B45), size: 22),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(kicker, style: const TextStyle(fontSize: 11, color: Color(0xFFA6193C), fontWeight: FontWeight.bold)),
            Text(title, style: GoogleFonts.notoSerifBengali(fontSize: 19, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }
}
