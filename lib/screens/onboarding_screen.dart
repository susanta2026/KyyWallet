import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../core/app_theme.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 142,
                height: 142,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: AppColors.gold.withValues(alpha: .8), width: 1.3),
                  boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: .12), blurRadius: 35, spreadRadius: 2)],
                ),
                child: Image.asset('assets/images/kyywallet_icon.png', fit: BoxFit.contain),
              ),
              const SizedBox(height: 28),
              const Text('KyyWallet', style: TextStyle(color: AppColors.goldLight, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -.8)),
              const SizedBox(height: 8),
              const Text('Your Money, Your Control.', style: TextStyle(color: Colors.white70, fontSize: 15, letterSpacing: .5)),
              const SizedBox(height: 34),
              const Icon(Icons.account_balance_wallet_rounded, color: AppColors.gold, size: 58),
              const SizedBox(height: 20),
              const Text('Kelola Keuangan\ndengan Lebih Mudah', textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 25, height: 1.25, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              const Text('Catat pemasukan, pengeluaran, dan semua saldo wallet dalam satu aplikasi yang sederhana dan elegan.',
                textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB8C1CE), fontSize: 14, height: 1.6)),
              const Spacer(flex: 3),
              SizedBox(
                height: 54,
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => controller.completeOnboarding(),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.navyDark,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: const Text('Mulai Sekarang', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                ),
              ),
              const SizedBox(height: 15),
              const Text('Gratis • Offline • Tanpa Iklan', style: TextStyle(color: Colors.white54, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}
