import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/convert_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'converting_screen.dart';

/// Step 2: "Make the notes yours".
class VideoDetailsScreen extends StatefulWidget {
  final VideoSource source;
  const VideoDetailsScreen({super.key, required this.source});

  @override
  State<VideoDetailsScreen> createState() => _VideoDetailsScreenState();
}

class _VideoDetailsScreenState extends State<VideoDetailsScreen> {
  String _outputs = 'en';
  String _sourceLang = 'auto';
  String _detail = 'detailed';
  bool _timestamps = true;

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      );

  void _generate() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConvertingScreen(
          source: widget.source,
          options: ConvertOptions(
            sourceLang: _sourceLang,
            outputs: _outputs,
            detail: _detail,
            timestamps: _timestamps,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.source;
    return Scaffold(
      appBar: AppBar(title: const Text('Video details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            GradientCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(s.isLink ? Icons.link : Icons.play_arrow_rounded,
                      color: AppColors.teal),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                    if (!s.isLink)
                      Text(formatBytes(s.size),
                          style: const TextStyle(color: Color(0xFFD7EFEB), fontSize: 13)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 22),
            const Text('Make the notes yours',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            _label('Notes language'),
            DropdownButtonFormField<String>(
              initialValue: _outputs,
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'ur', child: Text('Urdu (اردو)')),
                DropdownMenuItem(value: 'both', child: Text('English + Urdu')),
              ],
              onChanged: (v) => setState(() => _outputs = v!),
            ),
            _label('Language spoken in the video'),
            DropdownButtonFormField<String>(
              initialValue: _sourceLang,
              items: const [
                DropdownMenuItem(value: 'auto', child: Text('Auto-detect')),
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'ur', child: Text('Urdu (اردو)')),
              ],
              onChanged: (v) => setState(() => _sourceLang = v!),
            ),
            _label('Notes format'),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'summary', label: Text('Summary')),
                  ButtonSegment(value: 'detailed', label: Text('Detailed')),
                ],
                selected: {_detail},
                onSelectionChanged: (v) => setState(() => _detail = v.first),
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: AppColors.tealSoft,
                  selectedForegroundColor: AppColors.teal,
                ),
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _timestamps,
                onChanged: (v) => setState(() => _timestamps = v),
                title: const Text('Include timestamps',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Jump back to key video moments.'),
                activeColor: AppColors.teal,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.description_outlined, size: 20),
                label: const Text('Generate notes'),
                onPressed: _generate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
