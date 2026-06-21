import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers.dart';
import '../views/dashboard_view.dart';
import '../views/subjects_view.dart';
import '../views/lessons_view.dart';
import '../views/lesson_detail_view.dart';
import '../views/search_view.dart';
import '../views/profile_view.dart';

class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({super.key});

  @override
  Widget build(BuildContext context) {
    final studyProvider = Provider.of<StudyProvider>(context);
    final activeSubjectId = studyProvider.activeSubjectId;
    final activeLessonId = studyProvider.activeLessonId;

    // Resolve what body widget should be shown based on active nested navigation
    Widget bodyWidget;
    if (activeLessonId != null) {
      bodyWidget = LessonDetailView(lessonId: activeLessonId);
    } else if (activeSubjectId != null) {
      bodyWidget = LessonsView(subjectId: activeSubjectId);
    } else {
      switch (studyProvider.activeTabIndex) {
        case 0:
          bodyWidget = const DashboardView();
          break;
        case 1:
          bodyWidget = const SubjectsView();
          break;
        case 2:
          bodyWidget = const SearchView();
          break;
        case 3:
          bodyWidget = const ProfileView();
          break;
        default:
          bodyWidget = const DashboardView();
      }
    }

    // Determine layout based on screen width
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1024) {
          return DesktopLayout(body: bodyWidget);
        } else if (constraints.maxWidth >= 600) {
          return TabletLayout(body: bodyWidget);
        } else {
          return MobileLayout(body: bodyWidget);
        }
      },
    );
  }
}

// --- DESKTOP LAYOUT (Sidebar + Content Body) ---
class DesktopLayout extends StatelessWidget {
  final Widget body;
  const DesktopLayout({super.key, required this.body});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final studyProvider = Provider.of<StudyProvider>(context);
    final isDark = themeProvider.isDarkMode;

    final user = authProvider.currentUser;
    final username = user?.username ?? 'Student';
    final email = user?.email ?? '';

    return Scaffold(
      body: Row(
        children: [
          // Elegant Sidebar
          Container(
            width: 280,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              border: Border(
                right: BorderSide(
                  color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo & Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.menu_book_rounded,
                          color: Theme.of(context).colorScheme.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        'StudyTracker',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),

                // Navigation Items
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _SidebarNavItem(
                        icon: Icons.dashboard_outlined,
                        activeIcon: Icons.dashboard_rounded,
                        label: 'Dashboard',
                        isActive: studyProvider.activeTabIndex == 0 && studyProvider.activeSubjectId == null,
                        onTap: () => studyProvider.setTabIndex(0),
                      ),
                      const SizedBox(height: 8),
                      _SidebarNavItem(
                        icon: Icons.menu_book_outlined,
                        activeIcon: Icons.menu_book_rounded,
                        label: 'Subjects',
                        isActive: studyProvider.activeTabIndex == 1 || studyProvider.activeSubjectId != null,
                        onTap: () => studyProvider.setTabIndex(1),
                      ),
                      const SizedBox(height: 8),
                      _SidebarNavItem(
                        icon: Icons.search_rounded,
                        activeIcon: Icons.search_rounded,
                        label: 'Search',
                        isActive: studyProvider.activeTabIndex == 2,
                        onTap: () => studyProvider.setTabIndex(2),
                      ),
                      const SizedBox(height: 8),
                      _SidebarNavItem(
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profile',
                        isActive: studyProvider.activeTabIndex == 3,
                        onTap: () => studyProvider.setTabIndex(3),
                      ),
                    ],
                  ),
                ),

                // Theme Toggle & Profile Footer
                Divider(
                  color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                  indent: 16,
                  endIndent: 16,
                ),
                
                // Dark/Light Mode switch
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => themeProvider.toggleTheme(),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                        child: Row(
                          children: [
                            Icon(
                              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                              color: isDark ? Colors.amber : Colors.blueGrey[600],
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                isDark ? 'Light Mode' : 'Dark Mode',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: isDark ? Colors.white : const Color(0xFF334155),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // User Info Block
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark 
                          ? Colors.white.withOpacity(0.03) 
                          : Colors.black.withOpacity(0.02),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                          child: Text(
                            username.isNotEmpty ? username[0].toUpperCase() : 'U',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? Colors.blueGrey[400] : Colors.blueGrey[500],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.logout_rounded, size: 18, color: Colors.redAccent),
                          onPressed: () {
                            authProvider.logout();
                            studyProvider.clearData();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Main View Body
          Expanded(
            child: body,
          ),
        ],
      ),
    );
  }
}

// --- TABLET LAYOUT (Navigation Rail + Content Body) ---
class TabletLayout extends StatelessWidget {
  final Widget body;
  const TabletLayout({super.key, required this.body});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final studyProvider = Provider.of<StudyProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: studyProvider.activeTabIndex,
            onDestinationSelected: (index) => studyProvider.setTabIndex(index),
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            labelType: NavigationRailLabelType.selected,
            leading: Column(
              children: [
                const SizedBox(height: 16),
                Icon(
                  Icons.menu_book_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
                const SizedBox(height: 24),
              ],
            ),
            trailing: Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
                    color: isDark ? Colors.amber : Colors.blueGrey[600],
                    onPressed: () => themeProvider.toggleTheme(),
                  ),
                  const SizedBox(height: 12),
                  IconButton(
                    icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                    onPressed: () {
                      authProvider.logout();
                      studyProvider.clearData();
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard_rounded),
                label: Text('Dashboard'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: Text('Subjects'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.search_rounded),
                selectedIcon: Icon(Icons.search_rounded),
                label: Text('Search'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: Text('Profile'),
              ),
            ],
          ),
          VerticalDivider(
            thickness: 1,
            width: 1,
            color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
          ),
          Expanded(
            child: body,
          ),
        ],
      ),
    );
  }
}

// --- MOBILE LAYOUT (AppBar + Content Body + Bottom Bar) ---
class MobileLayout extends StatelessWidget {
  final Widget body;
  const MobileLayout({super.key, required this.body});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final studyProvider = Provider.of<StudyProvider>(context);
    final isDark = themeProvider.isDarkMode;

    // Select dynamic header text
    String headerTitle = 'StudyTracker';
    if (studyProvider.activeLessonId != null) {
      headerTitle = 'Lesson Details';
    } else if (studyProvider.activeSubjectId != null) {
      headerTitle = 'Subject Workspace';
    } else {
      switch (studyProvider.activeTabIndex) {
        case 0:
          headerTitle = 'Dashboard';
          break;
        case 1:
          headerTitle = 'Subjects';
          break;
        case 2:
          headerTitle = 'Search';
          break;
        case 3:
          headerTitle = 'Profile';
          break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          headerTitle,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        leading: (studyProvider.activeSubjectId != null || studyProvider.activeLessonId != null)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                onPressed: () => studyProvider.goBack(),
              )
            : null,
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            onPressed: () => themeProvider.toggleTheme(),
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
          ),
        ),
      ),
      body: body,
      bottomNavigationBar: (studyProvider.activeSubjectId == null && studyProvider.activeLessonId == null)
          ? BottomNavigationBar(
              currentIndex: studyProvider.activeTabIndex,
              onTap: (index) => studyProvider.setTabIndex(index),
              type: BottomNavigationBarType.fixed,
              selectedFontSize: 11,
              unselectedFontSize: 11,
              selectedItemColor: Theme.of(context).colorScheme.primary,
              unselectedItemColor: isDark ? Colors.blueGrey[400] : Colors.blueGrey[600],
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_outlined),
                  activeIcon: Icon(Icons.dashboard_rounded),
                  label: 'Dashboard',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.menu_book_outlined),
                  activeIcon: Icon(Icons.menu_book_rounded),
                  label: 'Subjects',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.search_rounded),
                  label: 'Search',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline_rounded),
                  activeIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            )
          : null, // Hide BottomBar when drilling down lessons/details to maximize screen space
    );
  }
}

// --- SUB-WIDGET FOR SIDEBAR ITEMS ---
class _SidebarNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          decoration: BoxDecoration(
            color: isActive
                ? Theme.of(context).colorScheme.primary.withOpacity(isDark ? 0.15 : 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                isActive ? activeIcon : icon,
                color: isActive
                    ? Theme.of(context).colorScheme.primary
                    : (isDark ? Colors.blueGrey[400] : Colors.blueGrey[600]),
                size: 22,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                    color: isActive
                        ? Theme.of(context).colorScheme.primary
                        : (isDark ? Colors.blueGrey[300] : const Color(0xFF334155)),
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
