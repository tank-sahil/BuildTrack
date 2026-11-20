import 'dart:async';

import 'package:build_track/Resorce/app_images.dart';
import 'package:flutter/material.dart';

import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';
import '../../pages/Comman/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {

  @override
  void initState() {
    super.initState();

    Timer(
      const Duration(seconds: 3),
          () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const OnboardingScreen(),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            Image.asset(
              AppImages.images[AppImages.logo],
              width: 300,
              height: 300,
              fit: BoxFit.contain,
            ),

            const SizedBox(height: 25),

            Text(
              'BuildTrack',
              style: AppTextStyles.heading1,
            ),

            const SizedBox(height: 8),

            Text(
              'Site Progress Made Transparent',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 35),

            SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}