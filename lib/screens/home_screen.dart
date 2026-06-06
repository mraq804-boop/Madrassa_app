import 'package:flutter/material.dart';
import '../widgets/feature_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primaryContainer,
              Theme.of(context).colorScheme.surface,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Assalamu Alaikum',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Welcome to Madrassa',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                          ),
                    ),
                  ],
                ),
              ),
              // Features Grid
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.1,
                    children: const [
                      FeatureCard(
                        icon: Icons.book,
                        title: 'Quran',
                        subtitle: 'Learn & Recite',
                        color: Color(0xFF2E7D32),
                      ),
                      FeatureCard(
                        icon: Icons.school,
                        title: 'Classes',
                        subtitle: 'Your Schedule',
                        color: Color(0xFF1976D2),
                      ),
                      FeatureCard(
                        icon: Icons.assignment,
                        title: 'Assignments',
                        subtitle: 'View Tasks',
                        color: Color(0xFFF57C00),
                      ),
                      FeatureCard(
                        icon: Icons.person,
                        title: 'Profile',
                        subtitle: 'Your Account',
                        color: Color(0xFF7B1FA2),
                      ),
                      FeatureCard(
                        icon: Icons.calendar_today,
                        title: 'Events',
                        subtitle: 'Upcoming',
                        color: Color(0xFFC2185B),
                      ),
                      FeatureCard(
                        icon: Icons.assessment,
                        title: 'Progress',
                        subtitle: 'Track Learning',
                        color: Color(0xFF0288D1),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
