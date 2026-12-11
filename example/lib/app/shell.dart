import 'package:material_ui/material_ui.dart';

import '../features/content_builder/content_list_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/history/history_screen.dart';
import '../features/scanner/scanner_screen.dart';
import '../features/settings/settings_screen.dart';
import 'app_state.dart';
import 'theme.dart';

/// Bottom-navigation shell: Home, Create, Scan, History, Settings.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return ValueListenableBuilder<int>(
      valueListenable: state.tab,
      builder: (context, index, _) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: IndexedStack(
            index: index,
            children: [
              const DashboardScreen(),
              const ContentListScreen(),
              // The camera must only run while its tab is visible.
              index == 2 ? const ScannerScreen() : const SizedBox.shrink(),
              HistoryScreen(active: index == 3),
              const SettingsScreen(),
            ],
          ),
          bottomNavigationBar: _NavBar(index: index, onTap: state.goTo),
        );
      },
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_rounded, 'Home'),
      (Icons.add_box_rounded, 'Create'),
      (Icons.qr_code_scanner_rounded, 'Scan'),
      (Icons.history_rounded, 'History'),
      (Icons.settings_rounded, 'Settings'),
    ];
    final dark = context.isDark;
    return Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF0E1627).op(0.96) : Colors.white.op(0.96),
        border: Border(top: BorderSide(color: dark ? Colors.white.op(0.07) : const Color(0xFFDDE5F2))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: i == index ? AppColors.primary.op(0.18) : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(items[i].$1,
                          size: 24, color: i == index ? AppColors.accent : context.cSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(items[i].$2,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                          color: i == index ? AppColors.accent : context.cSecondary,
                        )),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
