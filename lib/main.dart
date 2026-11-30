import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'widgets/bottom_nav_bar.dart';
import 'screens/home_screen.dart';
import 'screens/face_scanner_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/scan_look_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/saved_glams_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  if (!kIsWeb) {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
  }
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
  int _previousTabIndex = 0;

  void _onTabSelected(int index) {
    if (_currentTabIndex == index) return;
    setState(() {
      _previousTabIndex = _currentTabIndex;
      _currentTabIndex = index;
    });
  }

  void _navigateToScanLook() {
    Navigator.of(context).push(
      _createSlideRoute(
        ScanLookScreen(
          onBack: () => Navigator.of(context).pop(),
          onTabSelected: (index) {
            _onTabSelected(index);
          },
        ),
      ),
    );
  }

  void _navigateToSavedLooks() {
    Navigator.of(context).push(
      _createSlideRoute(
        SavedGlamsScreen(
          onBack: () => Navigator.of(context).pop(),
          onExploreTap: (index) {
            Navigator.of(context).push(
              _createSlideRoute(
                ExploreScreen(
                  onBack: () => Navigator.of(context).pop(),
                  onTabSelected: (tab) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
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

  Widget _buildCurrentTab(int index) {
    switch (index) {
      case 0:
        return KeyedSubtree(
          key: const ValueKey<int>(0),
          child: HomeScreen(
            onScanLookTap: _navigateToScanLook,
            onSavedLooksTap: _navigateToSavedLooks,
            onSeeAllTap: () => _onTabSelected(2),
            onProfileTap: () => _onTabSelected(3),
            onFaceScanTap: () => _onTabSelected(1),
            onExploreTap: () => _onTabSelected(2),
          ),
        );
      case 1:
        return const KeyedSubtree(
          key: ValueKey<int>(1),
          child: FaceScannerScreen(),
        );
      case 2:
        return const KeyedSubtree(
          key: ValueKey<int>(2),
          child: ExploreScreen(),
        );
      case 3:
        return KeyedSubtree(
          key: const ValueKey<int>(3),
          child: ProfileScreen(
            onSavedLooksTap: _navigateToSavedLooks,
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final secondaryAnim = ModalRoute.of(context)?.secondaryAnimation;

    Widget shellContent = Stack(
      children: [
        // Screen body depending on selected tab with smooth sliding transition
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            reverseDuration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            transitionBuilder: (Widget child, Animation<double> animation) {
              final isEntering = (child.key as ValueKey<int>).value == _currentTabIndex;
              final isMovingForward = _currentTabIndex > _previousTabIndex;

              if (isEntering) {
                final inOffset = Tween<Offset>(
                  begin: Offset(isMovingForward ? 1.0 : -1.0, 0.0),
                  end: Offset.zero,
                ).animate(animation);

                return SlideTransition(
                  position: inOffset,
                  child: child,
                );
              } else {
                final outOffset = Tween<Offset>(
                  begin: Offset.zero,
                  end: Offset(isMovingForward ? -0.25 : 0.25, 0.0),
                ).animate(animation);

                return SlideTransition(
                  position: outOffset,
                  child: child,
                );
              }
            },
            layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ...previousChildren,
                  ?currentChild,
                ],
              );
            },
            child: _buildCurrentTab(_currentTabIndex),
          ),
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
