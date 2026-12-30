import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_text.dart';

class AppBottomNavigationBarWidget extends StatelessWidget {
  final int currentIndex;
  final int overdueInstallmentsBadge;
  final ValueChanged<int> onTap;

  const AppBottomNavigationBarWidget({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.overdueInstallmentsBadge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final items = <_NavTabItem>[
      const _NavTabItem(
        label: AppStrings.navDashboard,
        icon: Icons.space_dashboard_outlined,
        activeIcon: Icons.space_dashboard_rounded,
      ),
      const _NavTabItem(
        label: AppStrings.navAccounts,
        icon: Icons.account_balance_wallet_outlined,
        activeIcon: Icons.account_balance_wallet_rounded,
      ),
      _NavTabItem(
        label: AppStrings.navInstallments,
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
        badgeCount: overdueInstallmentsBadge,
      ),
      const _NavTabItem(
        label: AppStrings.navPersons,
        icon: Icons.people_outline_rounded,
        activeIcon: Icons.people_rounded,
      ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: BgColor.bottomNavigation,
        border: Border(top: BorderSide(color: BorderColor.divider, width: 1)),
        boxShadow: [
          BoxShadow(
            color: BgColor.alwaysBlack.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 8,
            vertical: 6,
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _BottomNavTileWidget(
                    item: items[i],
                    isSelected: currentIndex == i,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTabItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;

  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badgeCount = 0,
  });
}

class _BottomNavTileWidget extends StatelessWidget {
  final _NavTabItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _BottomNavTileWidget({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeText = item.badgeCount > 99
        ? '${CurrencyFormatter.toPersianDigits('99')}+'
        : CurrencyFormatter.toPersianDigits('${item.badgeCount}');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? BgColor.primaryLight
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isSelected ? item.activeIcon : item.icon,
                    size: 22,
                    color: isSelected ? IconColor.primary : IconColor.second,
                  ),
                ),
                if (item.badgeCount > 0)
                  PositionedDirectional(
                    top: -2,
                    end: 4,
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      decoration: BoxDecoration(
                        color: BgColor.danger,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          color: ContentColor.onDanger,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: UiText.caption(
                text: item.label,
                color: isSelected ? ContentColor.primary : ContentColor.second,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
