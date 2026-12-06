import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../auth_service.dart';
import '../services/notes_store.dart';
import '../theme.dart';
import 'add_video_screen.dart';
import 'login_screen.dart';
import 'read_notes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _query = '';
  final _auth = AuthService();

  Future<void> _logout() async {
    await _auth.logout();
    NotesStore.instance.clear();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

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

  Widget _userCard() {
    final User? u = FirebaseAuth.instance.currentUser;
    final name = (u?.displayName != null && u!.displayName!.isNotEmpty)
        ? u.displayName!
        : (u?.email ?? 'User');
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(children: [
        CircleAvatar(
          backgroundColor: AppColors.brand,
          child: Text(initial, style: const TextStyle(color: Colors.white)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hello, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(u?.email ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ]),
        ),
        OutlinedButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout, size: 18),
          label: const Text('Logout'),
        ),
      ]),
    );
  }

  Widget _home() => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _userCard(),
          const Text('Turn videos into notes',
              style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text(
              'Paste a video link and get a readable note you can review anytime.',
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
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AddVideoScreen())),
                icon: const Icon(Icons.add),
                label: const Text('Convert a video'),
              ),
            ]),
          ),
        ],
      );

  Widget _saved() => ListenableBuilder(
        listenable: NotesStore.instance,
        builder: (context, _) {
          final notes = NotesStore.instance.notes
              .where((n) => n.title.toLowerCase().contains(_query.toLowerCase()))
              .toList();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Saved notes',
                  style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search notes',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (notes.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: Text('No saved notes yet')),
                ),
              for (final n in notes)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.description_outlined,
                        color: AppColors.brand),
                    title: Text(n.title),
                    subtitle: Text('${n.duration} video'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReadNotesScreen(
                          noteId: n.id,
                          title: n.title,
                          sections: n.sections,
                        ),
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => NotesStore.instance.delete(n.id),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}
