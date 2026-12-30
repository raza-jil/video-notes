import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../config/app_config.dart';
import '../models/convert_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'video_details_screen.dart';

/// Step 1: choose a video file from the phone OR paste a link.
class AddVideoScreen extends StatefulWidget {
  const AddVideoScreen({super.key});

  @override
  State<AddVideoScreen> createState() => _AddVideoScreenState();
}

class _AddVideoScreenState extends State<AddVideoScreen> {
  final _link = TextEditingController();
  XFile? _file;
  int _size = 0;
  String? _error;
  bool _picking = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  bool get _linkOk {
    final u = Uri.tryParse(_link.text.trim());
    return u != null && (u.scheme == 'http' || u.scheme == 'https') && u.host.contains('.');
  }

  bool get _canContinue => _file != null || _linkOk;

  Future<void> _pick() async {
    setState(() {
      _error = null;
      _picking = true;
    });
    try {
      final f = await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (f == null) return;
      final size = await f.length();
      if (size > AppConfig.maxVideoBytes) {
        setState(() => _error =
            'This video is ${formatBytes(size)}. The maximum allowed size is 500 MB. '
            'Try a shorter video or paste a link instead.');
        return;
      }
      setState(() {
        _file = f;
        _size = size;
        _link.clear(); // one source at a time
      });
    } catch (e) {
      setState(() => _error = 'Could not open your videos: $e');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _continue() {
    final source = _file != null
        ? VideoSource.file(_file!, _size)
        : VideoSource.link(_link.text.trim());
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => VideoDetailsScreen(source: source)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add video')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const Text('What would you like to convert?',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.15)),
            const SizedBox(height: 8),
            const Text('Choose a video file or add a link below.',
                style: TextStyle(fontSize: 15.5, color: AppColors.muted)),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(color: AppColors.tealSoft, shape: BoxShape.circle),
                  child: const Icon(Icons.upload_rounded, color: AppColors.teal),
                ),
                const SizedBox(height: 10),
                const Text('Upload a video',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 2),
                const Text('MP4, MOV, MKV or WebM · Up to 500 MB',
                    style: TextStyle(color: AppColors.muted, fontSize: 13)),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: _picking ? null : _pick,
                  child: _picking
                      ? const SizedBox(
                          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(_file == null ? 'Choose file' : 'Choose another'),
                ),
                if (_file != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                    decoration: BoxDecoration(
                        color: AppColors.tealSoft, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      const Icon(Icons.movie_outlined, size: 20, color: AppColors.teal),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('${_file!.name} · ${formatBytes(_size)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => setState(() {
                          _file = null;
                          _size = 0;
                        }),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(child: Text('or', style: TextStyle(color: AppColors.muted))),
            ),
            const Text('Paste a video link',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            TextField(
              controller: _link,
              keyboardType: TextInputType.url,
              autocorrect: false,
              onChanged: (_) => setState(() {
                if (_link.text.isNotEmpty && _file != null) {
                  _file = null; // typing a link replaces the chosen file
                  _size = 0;
                }
              }),
              decoration: InputDecoration(
                hintText: 'https://example.com/video.mp4',
                prefixIcon: const Icon(Icons.link),
                suffixIcon: _link.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_link.clear),
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _link.text.isNotEmpty && !_linkOk
                  ? 'This does not look like a valid link yet.'
                  : 'Use a publicly accessible video link.',
              style: TextStyle(
                  fontSize: 13,
                  color: _link.text.isNotEmpty && !_linkOk ? AppColors.danger : AppColors.muted),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _canContinue ? _continue : null,
                child: const Text('Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
