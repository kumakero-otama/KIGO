// 25-8-12 ロゴの画像を表示し、クリックしたらホーム画面に遷移する。

import 'package:flutter/material.dart';
import 'home_screen.dart';

class LogoScreen extends StatelessWidget {
  const LogoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      },
      child: const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Image(
            image: AssetImage('assets/images/kigo_logo.png'),
            width: 200, // サイズ調整
          ),
        ),
      ),
    );
  }
}