import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Shown right AFTER login/signup (first login), and again from Home > "How it works".
class GuidelineScreen extends StatefulWidget {
  final VoidCallback onDone;
  const GuidelineScreen({super.key, required this.onDone});

  @override
  State<GuidelineScreen> createState() => _GuidelineScreenState();
}

class _GuidelineScreenState extends State<GuidelineScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = <_GuidePage>[
    _GuidePage(Icons.videocam_outlined, 'Pick a clear video',
        'Good audio gives the most accurate notes.'),
    _GuidePage(Icons.translate, 'Choose the right language',
        'Select the language spoken in the video. Get notes in English, Urdu (اردو) or both.'),
    _GuidePage(Icons.upload_file, 'Stay within the limits',
        'Use a public video link, or a file up to 500 MB.'),
    _GuidePage(Icons.check_circle_outline, 'Review before you rely',
        'Check names, numbers and technical terms. You can edit every note.'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: widget.onDone, child: const Text('Skip')),
          ),
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) {
                final p = _pages[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IconTile(p.icon),
                    const SizedBox(height: 32),
                    Text(p.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(height: 12),
                    Text(p.text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, color: AppColors.muted, height: 1.4)),
                  ]),
                );
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _pages.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.all(4),
                height: 7,
                width: i == _page ? 24 : 7,
                decoration: BoxDecoration(
                  color: i == _page ? AppColors.teal : AppColors.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (last) {
                    widget.onDone();
                  } else {
                    _controller.nextPage(
                        duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                  }
                },
                child: Text(last ? 'Get started' : 'Next'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _GuidePage {
  final IconData icon;
  final String title;
  final String text;
  const _GuidePage(this.icon, this.title, this.text);
}
