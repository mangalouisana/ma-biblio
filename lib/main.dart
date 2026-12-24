import 'package:flutter/material.dart';
import 'constants/app_colors.dart';
import 'screens/signup_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Papyrus Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.parchemin,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.moka,
          primary: AppColors.moka,
          surface: AppColors.parchemin,
        ),
      ),
      home: const SignupScreen(),
    );
  }
}
