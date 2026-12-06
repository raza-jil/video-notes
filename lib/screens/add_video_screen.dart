import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/convert_request.dart';
import '../theme.dart';
import 'video_details_screen.dart';

class AddVideoScreen extends StatefulWidget {
  const AddVideoScreen({super.key});
  @override
  State<AddVideoScreen> createState() => _AddVideoScreenState();
}

class _AddVideoScreenState extends State<AddVideoScreen> {
  final _link = TextEditingController();
  String? _fileName;
  String? _fileSize;
  String? _error;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  String _mb(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  Future<void> _pick() async {
    try {
      final f = await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (f == null) return; // user cancelled
      final size = await f.length();
      if (size > 500 * 1024 * 1024) {
        setState(() => _error = 'This file is over 500 MB. Choose a smaller video.');
        return;
      }
      setState(() {
        _fileName = f.name;
        _fileSize = _mb(size);
        _link.clear();
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Could not open the gallery: $e');
    }
  }

  void _removeFile() => setState(() {
        _fileName = null;
        _fileSize = null;
      });

  void _continue() {
    final l = _link.text.trim();
    if (_fileName == null && l.isEmpty) {
      setState(() => _error = 'Choose a video file or paste a link to continue.');
      return;
    }
    if (_fileName == null) {
      final u = Uri.tryParse(l);
      final ok = u != null &&
          (u.scheme == 'http' || u.scheme == 'https') &&
          u.host.contains('.');
      if (!ok) {
        setState(() => _error = 'Enter a full link starting with http:// or https://');
        return;
      }
    }
    setState(() => _error = null);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoDetailsScreen(
          request: ConvertRequest(
            source: _fileName ?? l,
            isLink: _fileName == null,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('Add video'), backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          const Text('What would you like to convert?',
              style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Choose a video file or add a link below.',
              style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.line, width: 2),
            ),
            child: Column(children: [
              const CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.soft,
                child: Icon(Icons.upload_outlined, color: AppColors.brand),
              ),
              const SizedBox(height: 10),
              const Text('Upload a video',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const Text('MP4, MOV or WebM · Up to 500 MB',
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 14),
              OutlinedButton(onPressed: _pick, child: const Text('Choose file')),
              if (_fileName != null)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(children: [
                    const Icon(Icons.movie_outlined,
                        size: 20, color: AppColors.brand),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('$_fileName · $_fileSize',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.brand)),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: _removeFile,
                    ),
                  ]),
                ),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: Text('or', style: TextStyle(color: AppColors.muted))),
          ),
          const Text('Paste a video link',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          TextField(
            controller: _link,
            keyboardType: TextInputType.url,
            onChanged: (v) {
              if (v.isNotEmpty && _fileName != null) _removeFile();
            },
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.link),
              hintText: 'https://youtu.be/8uQh7Yp2Vn4',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.line),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text('Use a publicly accessible video link.',
              style: TextStyle(color: AppColors.muted, fontSize: 13)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _continue, child: const Text('Continue')),
        ],
      ),
    );
  }
}
