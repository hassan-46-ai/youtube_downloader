import 'package:flutter/material.dart';
import 'main_page.dart';
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'youtube downloader',
      theme: ThemeData(
          brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          selectedItemColor: Colors.white
        )

      ),
      home: const MainPage(),
    );
  }
}
