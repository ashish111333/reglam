import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';

class BeautyBottomNavBar extends StatelessWidget {
  /// Index of the currently active tab:
  /// 0: Home
  /// 1: Face Scanner
  /// 2: Explore
  /// 3: Profile
  /// -1: None (used for sub-screens like Scan a Makeup Look)
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const BeautyBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Padding(
        padding: const EdgeInsets.only(left: 32, right: 32, bottom: 8),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.navBarBg,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F351B2E),
                blurRadius: 16,
                offset: Offset(0, 4),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(
                index: 0,
                isSvg: true,
                svgAsset: 'assets/home_icon.svg',
              ),
              _buildNavItem(
                index: 1,
                iconData: LucideIcons.scanFace,
                iconSize: 22,
              ),
              _buildNavItem(
                index: 2,
                iconData: LucideIcons.layoutGrid,
                iconSize: 20,
              ),
              _buildNavItem(
                index: 3,
                iconData: LucideIcons.user,
                iconSize: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    IconData? iconData,
    bool isSvg = false,
    String? svgAsset,
    double iconSize = 20,
  }) {
    final isSelected = selectedIndex == index;
    final iconColor = isSelected ? AppColors.navIconSelected : AppColors.navIconUnselected;

    Widget iconWidget;
    if (isSvg && svgAsset != null) {
      iconWidget = SvgPicture.asset(
        svgAsset,
        width: 20,
        height: 20,
        colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
      );
    } else {
      iconWidget = Icon(
        iconData,
        size: iconSize,
        color: iconColor,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTabSelected(index),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: isSelected ? 40 : 32,
            height: isSelected ? 40 : 32,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.navSelectedPill : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Center(child: iconWidget),
          ),
        ),
      ),
    );
  }
}
