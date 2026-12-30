import 'package:flutter/material.dart';
import '../services/notes_api.dart';
import '../services/settings_service.dart';

/// Lets the user type the address of the computer that runs the backend.
Future<void> showServerDialog(BuildContext context) async {
  final controller = TextEditingController(text: await SettingsService.getBackendUrl());
  if (!context.mounted) return;
  String? result;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Conversion server'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Address of the computer running the backend, for example '
              'http://192.168.1.10:8000'),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: 'Server URL'),
          ),
          if (result != null)
            Padding(padding: const EdgeInsets.only(top: 12), child: Text(result!)),
        ]),
        actions: [
          TextButton(
            onPressed: () async {
              setD(() => result = 'Testing…');
              try {
                final h = await NotesApi(controller.text.trim()).health();
                setD(() => result = '✓ Connected (speech model: ${h['whisper_model']})');
              } catch (_) {
                setD(() => result =
                    '✗ Cannot connect. Check the address, the Wi-Fi and that the server is running.');
              }
            },
            child: const Text('Test'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await SettingsService.setBackendUrl(controller.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
}
