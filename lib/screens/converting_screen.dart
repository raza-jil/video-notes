import 'dart:async';
import 'package:flutter/material.dart';
import '../data/sample_notes.dart';
import '../models/convert_request.dart';
import '../theme.dart';
import 'notes_ready_screen.dart';

class ConvertingScreen extends StatefulWidget {
  final ConvertRequest request;
  const ConvertingScreen({super.key, required this.request});
  @override
  State<ConvertingScreen> createState() => _ConvertingScreenState();
}

class _ConvertingScreenState extends State<ConvertingScreen> {
  int _p = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 100), (t) {
      setState(() => _p += 2);
      if (_p >= 100) {
        t.cancel();
        if (!mounted) return;
        widget.request.result = buildSampleResult(widget.request);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => NotesReadyScreen(request: widget.request)),
        );
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Widget _step(String title, String sub, bool done, bool current) => ListTile(
        leading: CircleAvatar(
          radius: 14,
          backgroundColor: done ? AppColors.brand2 : AppColors.soft,
          child: done
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : current
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : null,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(sub),
      );

  @override
  Widget build(BuildContext context) {
    final secs = ((100 - _p) * 0.3).round().clamp(1, 30);
    return Scaffold(
      appBar: AppBar(
          title: const Text('Converting video'),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 10),
          Center(
            child: SizedBox(
              width: 170,
              height: 170,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                  width: 170,
                  height: 170,
                  child: CircularProgressIndicator(
                    value: _p / 100,
                    strokeWidth: 12,
                    strokeCap: StrokeCap.round,
                    backgroundColor: AppColors.line,
                    color: AppColors.brand2,
                  ),
                ),
                Text('$_p%',
                    style: const TextStyle(
                        fontSize: 36, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          const Center(
            child: Text('Turning video into notes',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          Center(
            child: Text('About $secs seconds remaining',
                style: const TextStyle(color: AppColors.muted)),
          ),
          const SizedBox(height: 18),
          _step('Video ready', 'Your video was received', true, false),
          _step('Creating your notes', 'Organizing key ideas and timestamps',
              _p >= 60, _p < 60),
          _step('Finishing touches', 'Your notes will be ready soon', _p >= 100,
              _p >= 60 && _p < 100),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel conversion'),
          ),
        ],
      ),
    );
  }
}
