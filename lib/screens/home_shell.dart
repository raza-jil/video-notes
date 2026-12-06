import 'package:flutter/material.dart';
import '../services/notes_service.dart';
import '../theme.dart';
import 'add_video_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _svc = NotesService();

  @override
  Widget build(BuildContext context) {
    final pages = [_home(), _saved()];
    return Scaffold(
      body: SafeArea(child: pages[_tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (v) => setState(() => _tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.folder_outlined), label: 'Saved'),
        ],
      ),
    );
  }

  Widget _home() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text('Turn videos into notes',
          style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      const Text(
          'Upload a video or paste a link and get a readable note you can review anytime.',
          style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF0B4F4B), AppColors.brand2]),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.videocam_outlined, color: Colors.white, size: 30),
          const SizedBox(height: 10),
          const Text('Start with a video',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800)),
          const Text('Upload a file or paste a video link.',
              style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.brand),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddVideoScreen()),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Convert a video'),
          ),
        ]),
      ),
    ],
  );

  Widget _saved() => Scaffold(
    backgroundColor: Colors.transparent,
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _svc.add(
        title: 'Introduction to Photosynthesis',
        sections: [
          {
            'time': '00:00',
            'title': 'What is photosynthesis?',
            'text':
            'Plants use sunlight to turn water and carbon dioxide into glucose.'
          },
        ],
      ),
      label: const Text('Add test note'),
      icon: const Icon(Icons.add),
    ),
    body: StreamBuilder(
      stream: _svc.watch(),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('${snap.error}'));
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('No saved notes yet'));
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Saved notes',
                style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            for (final d in docs)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.description_outlined,
                      color: AppColors.brand),
                  title: Text(d['title'] ?? ''),
                  subtitle: Text('${d['duration'] ?? ''} video'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _svc.delete(d.id),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}