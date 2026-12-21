import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_opens.dart';
import 'home_screen.dart';
import 'sounds.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Full screen, like other games.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const WordSearchApp());
  // Not awaited: the game must open even if audio cannot start.
  Sounds.init();
  recordOpen();
}

class WordSearchApp extends StatelessWidget {
  const WordSearchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'தமிழ் சொல் தேடல்',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF7B4DFF),
        fontFamily: 'NotoSansTamil',
      ),
      home: const HomeScreen(),
    );
  }
}
