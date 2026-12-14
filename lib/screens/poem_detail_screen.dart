import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../services/api_service.dart';
import '../services/audio_service.dart';
import '../services/bookmark_service.dart';
import 'poet_detail_screen.dart';

class PoemDetailScreen extends StatefulWidget {
  final int poemId;
  final Map<String, dynamic>? offlineFallback;
  const PoemDetailScreen({super.key, required this.poemId, this.offlineFallback});

  @override
  State<PoemDetailScreen> createState() => _PoemDetailScreenState();
}

class _PoemDetailScreenState extends State<PoemDetailScreen> {
  bool _loading = true;
  Map<String, dynamic>? _poem;
  double _fontSize = 17.0;
  bool _bookmarked = false;
  final TextEditingController _commentCtrl = TextEditingController();
  final GlobalKey _shareCardKey = GlobalKey();
  bool _generatingCard = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _bookmarked = await BookmarkService.isBookmarked(widget.poemId);
    final res = await ApiService.get('/poem_detail.php', {'id': '${widget.poemId}'});
    if (!mounted) return;
    if (res['ok'] == true && res['poem'] != null) {
      setState(() {
        _poem = res['poem'] as Map<String, dynamic>;
        _loading = false;
      });
    } else if (widget.offlineFallback != null) {
      setState(() {
        _poem = {
          'id': widget.poemId,
          'title': widget.offlineFallback!['title'],
          'poem_text': widget.offlineFallback!['poem_text'],
          'category': widget.offlineFallback!['category'],
          'subcategory': widget.offlineFallback!['subcategory'],
          'poet': {'name': widget.offlineFallback!['poet_name']},
          'share_url': '${ApiService.siteUrl}/poem.php?id=${widget.poemId}',
          'stats': {'view': 0, 'download': 0, 'print': 0},
          'reactions': {'like': 0, 'heart': 0, 'beautiful': 0, 'moved': 0},
          'recitations': [],
          'comments': [],
        };
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _shareAsImageCard() async {
    if (_poem == null || _generatingCard) return;
    setState(() => _generatingCard = true);
    try {
      await ApiService.trackStat('poem', widget.poemId, 'download');
      await Future.delayed(const Duration(milliseconds: 120));
      final boundary = _shareCardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/kobita_${widget.poemId}.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());

      final title = _poem!['title'] ?? '';
      final poet = _poem!['poet']?['name'] ?? '';
      final url = _poem!['share_url'] ?? '${ApiService.siteUrl}/poem.php?id=${widget.poemId}';

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'কবিতা: $title — কবি: $poet\nসম্পূর্ণ কবিতা পড়ুন: $url',
      );
      _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ছবি তৈরি করা যায়নি। আবার চেষ্টা করুন।')));
      }
    } finally {
      if (mounted) setState(() => _generatingCard = false);
    }
  }

  Future<void> _printOrPdf() async {
    if (_poem == null) return;
    await ApiService.trackStat('poem', widget.poemId, 'print');
    final font = await PdfGoogleFonts.notoSerifBengaliRegular();
    final boldFont = await PdfGoogleFonts.notoSerifBengaliBold();

    final title = (_poem!['title'] ?? '').toString();
    final poet = (_poem!['poet']?['name'] ?? '').toString();
    final cat = '${_poem!['category'] ?? ''} • ${_poem!['subcategory'] ?? ''}';
    final text = (_poem!['poem_text'] ?? '').toString();

    await Printing.layoutPdf(
      name: '$title - দক্ষিণ দিনাজপুরের কবিতা.pdf',
      onLayout: (PdfPageFormat format) async {
        final pdf = pw.Document();
        pdf.addPage(
          pw.MultiPage(
            pageFormat: format,
            margin: const pw.EdgeInsets.all(36),
            header: (ctx) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('দক্ষিণ দিনাজপুরের কবিতা', style: pw.TextStyle(font: boldFont, fontSize: 14, color: PdfColors.teal900)),
                pw.Text('ব্যবস্থাপনায় — দক্ষিণ দিনাজপুরের কলম (dakshindinajpurerkobita.in)',
                    style: pw.TextStyle(font: font, fontSize: 9, color: PdfColors.grey700)),
                pw.Divider(),
              ],
            ),
            build: (ctx) => [
              pw.SizedBox(height: 8),
              pw.Text(title, style: pw.TextStyle(font: boldFont, fontSize: 20)),
              pw.SizedBox(height: 4),
              pw.Text('কবি: $poet', style: pw.TextStyle(font: boldFont, fontSize: 13, color: PdfColors.brown800)),
              pw.Text(cat, style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey600)),
              pw.SizedBox(height: 16),
              pw.Text(text, style: pw.TextStyle(font: font, fontSize: 13, lineSpacing: 6)),
            ],
          ),
        );
        return pdf.save();
      },
    );
    _load();
  }

  Future<void> _nominateWeekly({bool confirmChange = false}) async {
    final res = await ApiService.postJson('/poem_interact.php', {
      'action': 'weekly_nominate',
      'poem_id': widget.poemId,
      'confirm_change': confirmChange,
    });
    if (!mounted) return;
    if (res['needs_confirm'] == true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('মনোনয়ন পরিবর্তন'),
          content: Text(res['message'] ?? ''),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('না')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('হ্যাঁ, পরিবর্তন করুন')),
          ],
        ),
      );
      if (ok == true) _nominateWeekly(confirmChange: true);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? 'সম্পন্ন')));
    if (res['ok'] == true) _load();
  }

  Future<void> _sendReaction(String type) async {
    final res = await ApiService.postJson('/poem_interact.php', {
      'action': 'reaction',
      'poem_id': widget.poemId,
      'reaction_type': type,
    });
    if (res['ok'] == true && mounted) {
      _load();
    }
  }

  Future<void> _postComment() async {
    final txt = _commentCtrl.text.trim();
    if (txt.isEmpty) return;
    final res = await ApiService.postJson('/poem_interact.php', {
      'action': 'comment',
      'poem_id': widget.poemId,
      'comment_text': txt,
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
    if (res['ok'] == true) {
      _commentCtrl.clear();
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    if (_poem == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('কবিতাটি পাওয়া যায়নি।')));
    }

    final p = _poem!;
    final stats = (p['stats'] as Map<String, dynamic>?) ?? {};
    final reactions = (p['reactions'] as Map<String, dynamic>?) ?? {};
    final recitations = (p['recitations'] as List<dynamic>?) ?? [];
    final comments = (p['comments'] as List<dynamic>?) ?? [];
    final poet = (p['poet'] as Map<String, dynamic>?) ?? {};
    final shareUrl = (p['share_url'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(p['title'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'ফন্ট ছোট করুন',
            icon: const Icon(Icons.text_decrease),
            onPressed: () => setState(() => _fontSize = (_fontSize - 1.5).clamp(13, 28)),
          ),
          IconButton(
            tooltip: 'ফন্ট বড় করুন',
            icon: const Icon(Icons.text_increase),
            onPressed: () => setState(() => _fontSize = (_fontSize + 1.5).clamp(13, 28)),
          ),
          IconButton(
            tooltip: 'অফলাইন বুকমার্ক',
            icon: Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () async {
              final saved = await BookmarkService.toggle(p);
              if (!mounted) return;
              setState(() => _bookmarked = saved);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(saved ? 'অফলাইন পড়ার জন্য সেভ হয়েছে' : 'বুকমার্ক সরানো হয়েছে')),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Transform.translate(
            offset: const Offset(-10000, 0),
            child: RepaintBoundary(
              key: _shareCardKey,
              child: Container(
                width: 420,
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDF7),
                  border: Border.all(color: const Color(0xFFC99543), width: 3),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(ApiService.logoAsset, width: 36, height: 36, fit: BoxFit.contain),
                        const SizedBox(width: 8),
                        Text('দক্ষিণ দিনাজপুরের কবিতা',
                            style: GoogleFonts.notoSansBengali(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF075B45))),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(p['title'] ?? '',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.notoSerifBengali(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 4),
                    Text('কবি — ${poet['name'] ?? ''}',
                        style: GoogleFonts.notoSansBengali(fontSize: 14, color: const Color(0xFFA6193C), fontWeight: FontWeight.bold)),
                    const Divider(height: 22, color: Color(0xFFC99543)),
                    Text(
                      (p['poem_text'] ?? '').toString(),
                      maxLines: 22,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.notoSerifBengali(fontSize: 15, height: 1.8, color: Colors.black87),
                    ),
                    const Divider(height: 24),
                    Text('পড়ুন: dakshindinajpurerkobita.in',
                        style: GoogleFonts.notoSansBengali(fontSize: 11, color: const Color(0xFF075B45), fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),

          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  Chip(label: Text(p['category'] ?? '', style: const TextStyle(fontSize: 12))),
                  if ((p['subcategory'] ?? '').toString().isNotEmpty)
                    Chip(label: Text(p['subcategory'] ?? '', style: const TextStyle(fontSize: 12))),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                p['title'] ?? '',
                style: GoogleFonts.notoSerifBengali(fontSize: 26, fontWeight: FontWeight.bold, color: const Color(0xFF075B45)),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: poet['id'] != null
                    ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => PoetDetailScreen(poetId: poet['id'] as int)))
                    : null,
                child: Text(
                  'কবি: ${poet['name'] ?? ''}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFA6193C)),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'পড়া: ${stats['view'] ?? 0}  •  ডাউনলোড: ${stats['download'] ?? 0}  •  প্রিন্ট/PDF: ${stats['print'] ?? 0}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const Divider(height: 24),
              SelectableText(
                p['poem_text'] ?? '',
                style: GoogleFonts.notoSerifBengali(fontSize: _fontSize, height: 1.9),
              ),
              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFC99543).withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('শেয়ার ও প্রিন্ট / PDF', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white),
                          icon: _generatingCard
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.image, size: 18),
                          label: const Text('কবিতার ছবি কার্ড শেয়ার (WhatsApp/FB)'),
                          onPressed: _shareAsImageCard,
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.print, size: 18),
                          label: const Text('প্রিন্ট / PDF'),
                          onPressed: _printOrPdf,
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('লিংক কপি'),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: shareUrl));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কবিতার লিংক কপি হয়েছে')));
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4F7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFA6193C).withOpacity(0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('পাঠকের মনোনয়ন', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFA6193C))),
                    const SizedBox(height: 4),
                    const Text('আপনার ভালো লাগা কবিতাটি হয়ে উঠুক এই সপ্তাহের কবিতা।', style: TextStyle(fontSize: 13, color: Colors.black87)),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFA6193C), foregroundColor: Colors.white),
                      icon: const Icon(Icons.favorite, size: 18),
                      label: Text((p['my_nominated_poem_id'] == widget.poemId)
                          ? 'আপনি এই কবিতাটি মনোনীত করেছেন'
                          : 'এই সপ্তাহের কবিতার জন্য মনোনীত করুন'),
                      onPressed: (p['my_nominated_poem_id'] == widget.poemId) ? null : () => _nominateWeekly(),
                    ),
                    const SizedBox(height: 6),
                    Text('এই সপ্তাহে মোট মনোনয়ন: ${p['weekly_nomination_count'] ?? 0}',
                        style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              const Text('আপনার অনুভূতি', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _reactionChip('like', '👍 ভালো লাগলো', reactions['like'] ?? 0, p['my_reaction'] == 'like'),
                  _reactionChip('heart', '❤️ হৃদয় ছুঁয়েছে', reactions['heart'] ?? 0, p['my_reaction'] == 'heart'),
                  _reactionChip('beautiful', '✨ সুন্দর', reactions['beautiful'] ?? 0, p['my_reaction'] == 'beautiful'),
                  _reactionChip('moved', '🥹 আবেগঘন', reactions['moved'] ?? 0, p['my_reaction'] == 'moved'),
                ],
              ),
              const SizedBox(height: 20),

              if (recitations.isNotEmpty) ...[
                const Text('এই কবিতার আবৃত্তি', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                ...recitations.map((r) {
                  final rec = r as Map<String, dynamic>;
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(backgroundColor: Color(0xFF075B45), child: Icon(Icons.play_arrow, color: Colors.white)),
                      title: Text(rec['title'] ?? ''),
                      subtitle: Text('কণ্ঠে: ${rec['performer_name']} • শোনা: ${rec['listen_count'] ?? 0} বার'),
                      onTap: () => AudioPlayerService.instance.playItem({
                        ...rec,
                        'title': p['title'],
                      }),
                    ),
                  );
                }),
                const SizedBox(height: 20),
              ],

              const Text('পাঠকের মন্তব্য', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              if (ApiService.isLoggedIn) ...[
                TextField(
                  controller: _commentCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'আপনার মন্তব্য লিখুন...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B45), foregroundColor: Colors.white),
                    onPressed: _postComment,
                    child: const Text('মন্তব্য পাঠান'),
                  ),
                ),
              ] else
                const Text('মন্তব্য করতে "আমার পাতা" ট্যাব থেকে সদস্য হিসেবে লগইন করুন।', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              ...comments.map((c) {
                final cm = c as Map<String, dynamic>;
                return Card(
                  margin: EdgeInsets.only(bottom: 8, left: cm['parent_id'] != null ? 24 : 0),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(cm['member_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(cm['comment_text'] ?? ''),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reactionChip(String key, String label, int count, bool active) {
    return ActionChip(
      backgroundColor: active ? const Color(0xFF075B45).withOpacity(0.18) : null,
      label: Text('$label ($count)'),
      onPressed: () => _sendReaction(key),
    );
  }
}
