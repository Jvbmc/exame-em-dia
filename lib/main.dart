import 'package:flutter/material.dart';

void main() {
  runApp(const ExameEmDiaApp());
}

class ExameEmDiaApp extends StatelessWidget {
  const ExameEmDiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Exame em Dia',
      home: Scaffold(body: Center(child: Text('Exame em Dia'))),
    );
  }
}
