import 'package:flutter/material.dart';
import 'package:tutor_preethi/widgets/home_dashboard.dart';

void main() => runApp(
  MaterialApp(
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFC93C10)),
      scaffoldBackgroundColor: Colors.white,
    ),
    home: Scaffold(
      appBar: AppBar(title: const Text('Arivora'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: HomeDashboard(
              name: 'Dinesh',
              boardName: 'Tamil Nadu State Board',
              onChangeBoard: () {},
              onTuition: () {},
              onQuizzes: () {},
              onSimulations: () {},
              onHelp: () {},
            ),
          ),
        ),
      ),
    ),
  ),
);
