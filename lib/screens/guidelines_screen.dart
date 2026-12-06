import 'package:flutter/material.dart';
import '../theme.dart';
import 'login_screen.dart';

class GuidelinesScreen extends StatefulWidget {
  const GuidelinesScreen({super.key});
  @override
  State<GuidelinesScreen> createState() => _GuidelinesScreenState();
}

class _GuidelinesScreenState extends State<GuidelinesScreen> {
  final _ctrl = PageController();
  int _i = 0;

  static const _pages = [
    (Icons.videocam_outlined, 'Pick a clear video',
        'Good audio gives the most accurate notes.'),
    (Icons.translate, 'Choose the right language',
        'Select the language spoken in the video.'),
    (Icons.upload_file, 'Stay within the limits',
        'Use a public video link, or a file up to 500 MB.'),
    (Icons.check_circle_outline, 'Review before you rely',
        'Check names, numbers and technical terms.'),
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _finish() => Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: _finish, child: const Text('Skip')),
          ),
          Expanded(
            child: PageView.builder(
              controller: _ctrl,
              itemCount: _pages.length,
              onPageChanged: (v) => setState(() => _i = v),
              itemBuilder: (_, k) {
                final p = _pages[k];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [AppColors.brand, AppColors.brand2]),
                          borderRadius: BorderRadius.circular(34),
                        ),
                        child: Icon(p.$1, size: 48, color: Colors.white),
                      ),
                      const SizedBox(height: 28),
                      Text(p.$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      Text(p.$3,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _pages.length,
              (k) => AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.all(4),
                width: k == _i ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: k == _i ? AppColors.brand2 : AppColors.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: FilledButton(
              onPressed: () {
                if (_i < _pages.length - 1) {
                  _ctrl.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut);
                } else {
                  _finish();
                }
              },
              child: Text(_i == _pages.length - 1 ? 'Get started' : 'Next'),
            ),
          ),
        ]),
      ),
    );
  }
}
