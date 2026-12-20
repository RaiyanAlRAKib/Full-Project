import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'auth_service.dart';
import 'explore_courses_tab.dart';
import 'login_page.dart';
import 'my_courses_tab.dart';
import 'notification_service.dart';
import 'widgets/brand_mark.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  static const _titles = ['Explore', 'My courses'];

  // Both tabs listen to this. Bumping it makes them reload their data.
  final _changeSignal = ValueNotifier<int>(0);
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Asks for notification permission and saves this phone's push token.
    NotificationService.registerForCurrentUser();
  }

  @override
  void dispose() {
    _changeSignal.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    final extended = width >= 1200;

    final content = IndexedStack(
      index: _index,
      children: [
        ExploreCoursesTab(changeSignal: _changeSignal),
        MyCoursesTab(changeSignal: _changeSignal),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  backgroundColor: Colors.white,
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  extended: extended,
                  labelType: extended
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  indicatorColor: AppColors.primary.withValues(alpha: 0.12),
                  selectedIconTheme: const IconThemeData(color: AppColors.primary),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedIconTheme: const IconThemeData(color: AppColors.textMuted),
                  unselectedLabelTextStyle: const TextStyle(color: AppColors.textMuted),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: BrandMark(size: 36, showName: extended),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.explore_outlined),
                      selectedIcon: Icon(Icons.explore),
                      label: Text('Explore'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.school_outlined),
                      selectedIcon: Icon(Icons.school),
                      label: Text('My courses'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            )
          : content,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore),
                  label: 'Explore',
                ),
                NavigationDestination(
                  icon: Icon(Icons.school_outlined),
                  selectedIcon: Icon(Icons.school),
                  label: 'My courses',
                ),
              ],
            ),
    );
  }
}