import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkSurface,
        title: const Text('About'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'About CodeCrush',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Text(
            'CodeCrush is a mobile game designed to improve your coding, typing, and binary skills while keeping the experience fun and engaging.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.white50,
                  height: 1.6,
                ),
          ),
          const SizedBox(height: 24),
          _AboutCard(
            title: 'Version',
            content: '1.0.0',
          ),
          const SizedBox(height: 16),
          _AboutCard(
            title: 'Developer',
            content: 'CodeCrush Team',
          ),
          const SizedBox(height: 16),
          _AboutCard(
            title: 'Why CodeCrush?',
            content: 'Play fast-paced game modes, complete lessons, and track your progress in an interactive learning experience.',
          ),
          const SizedBox(height: 16),
          _AboutCard(
            title: 'Contact',
            content: 'support@codecrush.app',
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.white50,
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }
}
