import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/theme/theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const XperienceFxApp());
}

class XperienceFxApp extends StatelessWidget {
  const XperienceFxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'XperienceFx',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const Scaffold(
        body: Center(child: Text('XperienceFx Foundation')),
      ),
    );
  }
}
