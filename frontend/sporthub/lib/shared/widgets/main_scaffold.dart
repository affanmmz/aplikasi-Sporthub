import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/booking/presentation/venue_list_screen.dart';
import '../../features/community/presentation/community_radar_screen.dart';
import '../../features/challenge/presentation/challenge_board_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    VenueListScreen(),
    CommunityRadarScreen(),
    ChallengeBoardScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 600;
    final isDesktop = width >= 1024;

    final bodyContent = AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.02),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<int>(_currentIndex),
        child: _screens[_currentIndex],
      ),
    );

    if (isMobile) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: bodyContent,
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: AppColors.cardSurface,
            border: Border(top: BorderSide(color: Color(0xFF521A10), width: 1)),
          ),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            type: BottomNavigationBarType.fixed,
            backgroundColor: AppColors.cardSurface,
            selectedItemColor: AppColors.primaryRed,
            unselectedItemColor: AppColors.textSecondary,
            selectedFontSize: 12,
            unselectedFontSize: 11,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Beranda'),
              BottomNavigationBarItem(icon: Icon(Icons.stadium_rounded), label: 'Lapangan'),
              BottomNavigationBarItem(icon: Icon(Icons.radar_rounded), label: 'Komunitas'),
              BottomNavigationBarItem(icon: Icon(Icons.sports_kabaddi_rounded), label: 'Lawan'),
              BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
            ],
          ),
        ),
      );
    }

    // Tablet / iPad (600..1023) & Laptop / Desktop (>= 1024)
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          NavigationRail(
            extended: isDesktop,
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) => setState(() => _currentIndex = index),
            backgroundColor: AppColors.cardSurface,
            indicatorColor: AppColors.primaryRed.withValues(alpha: 0.18),
            selectedIconTheme: const IconThemeData(color: AppColors.primaryRed),
            unselectedIconTheme: const IconThemeData(color: AppColors.textSecondary),
            selectedLabelTextStyle: const TextStyle(
              color: AppColors.primaryRed,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            unselectedLabelTextStyle: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.home_filled),
                label: Text('Beranda'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.stadium_rounded),
                label: Text('Lapangan'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.radar_rounded),
                label: Text('Komunitas'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.sports_kabaddi_rounded),
                label: Text('Lawan'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.person_rounded),
                label: Text('Profil'),
              ),
            ],
          ),
          const VerticalDivider(width: 1, thickness: 1, color: Color(0xFF521A10)),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isDesktop ? 1120 : 840),
                child: bodyContent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}