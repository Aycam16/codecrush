import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkSurface,
        title: const Text('Help'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Need help?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Text(
            'If you need help using CodeCrush, start with the sections below. Each game includes quick tips, and your settings can be adjusted at any time.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.white50,
                  height: 1.6,
                ),
          ),
          const SizedBox(height: 24),
          _HelpSection(
            title: 'How to play',
            items: [
              'Choose a game mode from the home screen.',
              'Use the settings menu to enable/disable music and adjust volume.',
              'Follow on-screen instructions for each game.',
              'Answer each lesson question and tap Next to continue.',
            ],
          ),
          const SizedBox(height: 24),
          _HelpSection(
            title: 'Tips',
            items: [
              'Keep your focus on the target word or number input.',
              'Use the feedback colors to know when you are correct or wrong.',
              'For lesson quizzes, select the right option and proceed to the next question.',
              'Music can be toggled off if it is distracting.',
            ],
          ),
          const SizedBox(height: 24),
          _HelpSection(
            title: 'Need more support?',
            items: [
              'Restart the app if you see any playback or display issues.',
              'Check your device volume and mute settings for audio problems.',
              'If a feature does not work, try updating the app and reopening the page.',
            ],
          ),
        ],
      ),
    );
  }
}

class _HelpSection extends StatelessWidget {
  const _HelpSection({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 12),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• ', style: TextStyle(color: AppColors.white)),
                Expanded(
                  child: Text(
                    item,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.white50,
                          height: 1.5,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
