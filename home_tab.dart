import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/note_models.dart';
import '../services/auth_service.dart';
import '../services/notes_repository.dart';
import '../theme/app_theme.dart';
import '../utils/error_helper.dart';
import '../widgets/common.dart';
import '../widgets/server_dialog.dart';
import 'add_video_screen.dart';
import 'guideline_screen.dart';
import 'notes_ready_screen.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback onOpenSaved;
  const HomeTab({super.key, required this.onOpenSaved});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _auth = AuthService();
  final _repo = NotesRepository();
  bool _loggingOut = false;

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    try {
      await _auth.signOut();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loggingOut = false);
      await showFriendlyErrorDialog(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.userChanges,
      initialData: _auth.currentUser,
      builder: (context, snap) {
        final user = snap.data;
        final full = (user?.displayName ?? '').trim();
        final first = full.isEmpty ? 'there' : full.split(' ').first;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            AppCard(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.teal,
                  child: Text(first[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Hello, $first',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text(user?.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ]),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12)),
                  icon: _loggingOut
                      ? const SizedBox(
                          width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.logout, size: 18),
                  label: const Text('Logout'),
                  onPressed: _loggingOut ? null : _logout,
                ),
              ]),
            ),
            const SizedBox(height: 28),
            const Text('Turn videos into notes',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.15)),
            const SizedBox(height: 8),
            const Text('Add a video file or a link and get readable notes in English or Urdu.',
                style: TextStyle(fontSize: 16, color: AppColors.muted, height: 1.35)),
            const SizedBox(height: 20),
            GradientCard(
              padding: const EdgeInsets.all(22),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.videocam_outlined, color: Colors.white, size: 28),
                const SizedBox(height: 14),
                const Text('Start with a video',
                    style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Upload a file or paste a video link.',
                    style: TextStyle(color: Color(0xFFD7EFEB), fontSize: 15)),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white, foregroundColor: AppColors.teal),
                    icon: const Icon(Icons.add),
                    label: const Text('Convert a video'),
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const AddVideoScreen())),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 28),
            Row(children: [
              const Expanded(
                child: Text('Recent notes',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              TextButton(onPressed: widget.onOpenSaved, child: const Text('See all')),
            ]),
            const SizedBox(height: 4),
            StreamBuilder<List<SavedNote>>(
              stream: _repo.watch(),
              builder: (context, s) {
                if (s.hasError) {
                  return Text(friendlyError(s.error!),
                      style: const TextStyle(color: AppColors.muted));
                }
                if (!s.hasData) {
                  return const Padding(
                      padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
                }
                final notes = s.data!.take(3).toList();
                if (notes.isEmpty) {
                  return const AppCard(
                    child: Text('Your converted notes will appear here.',
                        style: TextStyle(color: AppColors.muted)),
                  );
                }
                return Column(children: [
                  for (final n in notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: NoteListTile(note: n),
                    ),
                ]);
              },
            ),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.help_outline, size: 18),
                  label: const Text('How it works'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (ctx) => GuidelineScreen(onDone: () => Navigator.pop(ctx))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.dns_outlined, size: 18),
                  label: const Text('Server'),
                  onPressed: () => showServerDialog(context),
                ),
              ),
            ]),
          ],
        );
      },
    );
  }
}

/// One row in "Recent notes" / "Saved notes".
class NoteListTile extends StatelessWidget {
  final SavedNote note;
  final Widget? trailing;
  const NoteListTile({super.key, required this.note, this.trailing});

  String _date(DateTime? d) {
    if (d == null) return 'Saving…';
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)}';
  }

  @override
  Widget build(BuildContext context) {
    final langs = note.languages.map((l) => l == 'ur' ? 'اردو' : 'English').join(' · ');
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => NotesReadyScreen(notifier: ValueNotifier<SavedNote>(note))),
      ),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              color: AppColors.tealSoft, borderRadius: BorderRadius.circular(12)),
          child: Icon(note.source == 'link' ? Icons.link : Icons.description_outlined,
              color: AppColors.teal),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(note.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
            const SizedBox(height: 2),
            Text('${_date(note.createdAt)}  ·  $langs',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ]),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}
