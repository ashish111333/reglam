import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'widgets/bottom_nav_bar.dart';
import 'screens/home_screen.dart';
import 'screens/face_scanner_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/scan_look_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/my_glams_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );
  runApp(const ReGlamApp());
}

class ReGlamApp extends StatelessWidget {
  const ReGlamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReGlam',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainNavigationShell(),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentTabIndex = 0;

  void _onTabSelected(int index) {
    setState(() {
      _currentTabIndex = index;
    });
  }

  void _navigateToScanLook() {
    Navigator.of(context).push(
      _createSlideRoute(
        ScanLookScreen(
          onBack: () => Navigator.of(context).pop(),
          onTabSelected: (index) {
            setState(() {
              _currentTabIndex = index;
            });
          },
        ),
      ),
    );
  }

  void _navigateToSavedLooks() {
    Navigator.of(context).push(
      _createSlideRoute(
        MyGlamsScreen(
          onBack: () => Navigator.of(context).pop(),
          onExploreTap: (index) {
            setState(() {
              _currentTabIndex = index;
            });
            Navigator.of(context).pushReplacement(
              _createSlideRoute(
                ExploreScreen(
                  onBack: () {
                    setState(() {
                      _currentTabIndex = 0;
                    });
                    Navigator.of(context).pop();
                  },
                  onTabSelected: (tab) {
                    Navigator.of(context).pop();
                    _onTabSelected(tab);
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Route _createSlideRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const curve = Curves.easeOutCubic;

        final slideIn = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).chain(CurveTween(curve: curve));

        final slideOut = Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.25, 0.0),
        ).chain(CurveTween(curve: curve));

        return SlideTransition(
          position: secondaryAnimation.drive(slideOut),
          child: SlideTransition(
            position: animation.drive(slideIn),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final secondaryAnim = ModalRoute.of(context)?.secondaryAnimation;

    Widget shellContent = Stack(
      children: [
        // Screen body depending on selected tab
        IndexedStack(
          index: _currentTabIndex,
          children: [
            HomeScreen(
              onScanLookTap: _navigateToScanLook,
              onSavedLooksTap: _navigateToSavedLooks,
              onSeeAllTap: () => _onTabSelected(2),
              onProfileTap: () => _onTabSelected(3),
              onFaceScanTap: () => _onTabSelected(1),
            ),
            const FaceScannerScreen(),
            const ExploreScreen(),
            ProfileScreen(
              onSavedLooksTap: _navigateToSavedLooks,
            ),
          ],
        ),

        // Reusable Floating Bottom Navigation Bar
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: BeautyBottomNavBar(
            selectedIndex: _currentTabIndex,
            onTabSelected: _onTabSelected,
          ),
        ),
      ],
    );

    if (secondaryAnim != null) {
      final homeSlideLeft = secondaryAnim.drive(
        Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.25, 0.0),
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
      );

      shellContent = SlideTransition(
        position: homeSlideLeft,
        child: shellContent,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: shellContent,
    );
  }
}
