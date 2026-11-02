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
        padding: const EdgeInsets.only(left: 26, right: 26, bottom: 10),
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: AppColors.navBarBg,
            borderRadius: BorderRadius.circular(34),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12351B2E),
                blurRadius: 20,
                offset: Offset(0, 6),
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
                iconSize: 22,
              ),
              _buildNavItem(
                index: 1,
                iconData: LucideIcons.scanFace,
                iconSize: 24,
              ),
              _buildNavItem(
                index: 2,
                iconData: LucideIcons.layoutGrid,
                iconSize: 22,
              ),
              _buildNavItem(
                index: 3,
                iconData: LucideIcons.user,
                iconSize: 22,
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
    double iconSize = 22,
  }) {
    final isSelected = selectedIndex == index;
    final iconColor = isSelected ? AppColors.navIconSelected : AppColors.navIconUnselected;

    Widget iconWidget;
    if (isSvg && svgAsset != null) {
      iconWidget = SvgPicture.asset(
        svgAsset,
        width: iconSize,
        height: iconSize,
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
        width: 52,
        height: 52,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: isSelected ? 44 : 36,
            height: isSelected ? 44 : 36,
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
