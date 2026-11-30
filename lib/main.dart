import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'config/home_card_assets.dart';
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final useDesktopSidebar = screenWidth >= 840;

    final tabSwitcher = AnimatedSwitcher(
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
    );

    Widget shellContent = useDesktopSidebar
        ? Row(
            children: [
              _DesktopSideNavRail(
                selectedIndex: _currentTabIndex,
                onTabSelected: _onTabSelected,
              ),
              Expanded(child: tabSwitcher),
            ],
          )
        : Stack(
            children: [
              Positioned.fill(child: tabSwitcher),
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

class _DesktopSideNavRail extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const _DesktopSideNavRail({
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 224,
      decoration: const BoxDecoration(
        color: Color(0xFFFAF6F2),
        border: Border(
          right: BorderSide(color: Color(0xFFE9DDD5), width: 1),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 10, bottom: 28),
                child: Image.asset(
                  HomeCardAssets.logo,
                  height: 40,
                  fit: BoxFit.contain,
                ),
              ),
              _SideNavItem(
                label: 'Home',
                isActive: selectedIndex == 0,
                isSvg: true,
                svgAsset: 'assets/home_icon.svg',
                onTap: () => onTabSelected(0),
              ),
              const SizedBox(height: 8),
              _SideNavItem(
                label: 'Face Scan',
                isActive: selectedIndex == 1,
                iconData: LucideIcons.scanFace,
                onTap: () => onTabSelected(1),
              ),
              const SizedBox(height: 8),
              _SideNavItem(
                label: 'Explore',
                isActive: selectedIndex == 2,
                iconData: LucideIcons.layoutGrid,
                onTap: () => onTabSelected(2),
              ),
              const SizedBox(height: 8),
              _SideNavItem(
                label: 'Profile',
                isActive: selectedIndex == 3,
                iconData: LucideIcons.user,
                onTap: () => onTabSelected(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  final String label;
  final bool isActive;
  final bool isSvg;
  final String? svgAsset;
  final IconData? iconData;
  final VoidCallback onTap;

  const _SideNavItem({
    required this.label,
    required this.isActive,
    this.isSvg = false,
    this.svgAsset,
    this.iconData,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.accentPink : const Color(0xFF382321);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFFDECEF) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            if (isSvg && svgAsset != null)
              SvgPicture.asset(
                svgAsset!,
                width: 21,
                height: 21,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              )
            else if (iconData != null)
              Icon(iconData, size: 21, color: color),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 15,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
