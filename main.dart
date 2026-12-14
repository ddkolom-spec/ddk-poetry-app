import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api_service.dart';
import 'services/audio_service.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'screens/listen_screen.dart';
import 'screens/events_screen.dart';
import 'screens/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.init();
  final prefs = await SharedPreferences.getInstance();
  final dark = prefs.getBool('ddk_dark_mode') ?? false;
  runApp(DDKPoetryApp(initialDarkMode: dark));
}

class DDKPoetryApp extends StatefulWidget {
  final bool initialDarkMode;
  const DDKPoetryApp({super.key, required this.initialDarkMode});

  static _DDKPoetryAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_DDKPoetryAppState>();

  @override
  State<DDKPoetryApp> createState() => _DDKPoetryAppState();
}

class _DDKPoetryAppState extends State<DDKPoetryApp> {
  late bool isDarkMode;

  @override
  void initState() {
    super.initState();
    isDarkMode = widget.initialDarkMode;
  }

  Future<void> toggleDarkMode() async {
    setState(() => isDarkMode = !isDarkMode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ddk_dark_mode', isDarkMode);
  }

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF075B45);
    const crimson = Color(0xFFA6193C);
    const cream = Color(0xFFFFFDF7);

    final lightTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: emerald,
        primary: emerald,
        secondary: crimson,
        surface: cream,
      ),
      scaffoldBackgroundColor: const Color(0xFFF9F4EA),
      textTheme: GoogleFonts.notoSansBengaliTextTheme(),
      appBarTheme: const AppBarTheme(
        backgroundColor: emerald,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
    );

    final darkTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF239B7A),
        brightness: Brightness.dark,
        primary: const Color(0xFF39B996),
        secondary: const Color(0xFFE05275),
      ),
      scaffoldBackgroundColor: const Color(0xFF121816),
      textTheme: GoogleFonts.notoSansBengaliTextTheme(ThemeData.dark().textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0B2B22),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
    );

    return MaterialApp(
      title: 'দক্ষিণ দিনাজপুরের কবিতা',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    SearchScreen(),
    ListenScreen(),
    EventsScreen(),
    DashboardScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: _screens,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: AudioPlayerService.instance,
            builder: (context, _) {
              final audio = AudioPlayerService.instance;
              final item = audio.currentItem;
              if (item == null) return const SizedBox.shrink();
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF075B45),
                  border: Border(top: BorderSide(color: Colors.amber.shade200, width: 1.5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.graphic_eq, color: Colors.amberAccent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item['title'] ?? 'আবৃত্তি',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          Text(
                            'কণ্ঠে: ${item['performer_name'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(audio.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                          color: Colors.white, size: 32),
                      onPressed: () => audio.togglePlay(),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                      onPressed: () => audio.stop(),
                    ),
                  ],
                ),
              );
            },
          ),
          NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'প্রচ্ছদ'),
              NavigationDestination(icon: Icon(Icons.search), selectedIcon: Icon(Icons.manage_search), label: 'খুঁজুন'),
              NavigationDestination(icon: Icon(Icons.headphones_outlined), selectedIcon: Icon(Icons.headphones), label: 'শুনুন'),
              NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'আয়োজন'),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'আমার পাতা'),
            ],
          ),
        ],
      ),
    );
  }
}
