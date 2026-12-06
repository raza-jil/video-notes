import 'package:flutter/material.dart';
import '../models/convert_request.dart';
import '../theme.dart';
import 'converting_screen.dart';

class VideoDetailsScreen extends StatefulWidget {
  final ConvertRequest request;
  const VideoDetailsScreen({super.key, required this.request});
  @override
  State<VideoDetailsScreen> createState() => _VideoDetailsScreenState();
}

class _VideoDetailsScreenState extends State<VideoDetailsScreen> {
  static const _langs = ['English', 'Urdu', 'Arabic', 'Spanish', 'French'];

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return Scaffold(
      appBar: AppBar(
          title: const Text('Video details'),
          backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF0B4F4B), AppColors.brand2]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(children: [
              const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.play_arrow, color: AppColors.brand),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  r.source,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('Make the notes yours',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          const Text('Notes language',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: r.language,
            items: _langs
                .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                .toList(),
            onChanged: (v) => setState(() => r.language = v ?? r.language),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.line),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Notes format',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Summary', label: Text('Summary')),
              ButtonSegment(value: 'Detailed', label: Text('Detailed')),
            ],
            selected: {r.format},
            onSelectionChanged: (s) => setState(() => r.format = s.first),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              title: const Text('Include timestamps',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Jump back to key video moments.'),
              value: r.timestamps,
              onChanged: (v) => setState(() => r.timestamps = v),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            icon: const Icon(Icons.description_outlined),
            label: const Text('Generate notes'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ConvertingScreen(request: r)),
            ),
          ),
        ],
      ),
    );
  }
}
