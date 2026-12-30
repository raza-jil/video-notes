import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/guideline_screen.dart';
import 'screens/main_shell.dart';
import 'screens/login_screen.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Only on Chrome/web: helps when the network blocks Firestore's default
  // connection. Wrapped in try/catch so it can never stop the app.
  if (kIsWeb) {
    try {
      FirebaseFirestore.instance.settings =
          const Settings(webExperimentalForceLongPolling: true);
    } catch (e) {
      debugPrint('Firestore settings skipped: $e');
    }
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Video to Notes',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Flow:  Login / Sign Up  ->  Guideline (first login)  ->  Home
      // Firebase remembers the logged-in user. authStateChanges() tells us:
      //   user != null -> Guideline (if not seen yet) then Home
      //   user == null -> Login screen (also shown right after logout)
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          if (!snap.hasData) return const LoginScreen();
          return GuidelineGate(key: ValueKey(snap.data!.uid), uid: snap.data!.uid);
        },
      ),
    );
  }
}

/// Shows the guideline once per account, right after the user has logged in.
class GuidelineGate extends StatefulWidget {
  final String uid;
  const GuidelineGate({super.key, required this.uid});

  @override
  State<GuidelineGate> createState() => _GuidelineGateState();
}

class _GuidelineGateState extends State<GuidelineGate> {
  late final Future<bool> _seen = SettingsService.hasSeenGuideline(widget.uid);
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _seen,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snap.data! || _done) return const MainShell();
        return GuidelineScreen(onDone: () async {
          await SettingsService.markGuidelineSeen(widget.uid);
          if (mounted) setState(() => _done = true);
        });
      },
    );
  }
}
