import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'dashboard.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const DashboardScreen(),
    const Center(child: Text("تاریخچه اتصالات (بزودی)", style: TextStyle(color: Colors.white54, fontFamily: 'Vazirmatn'))),
    const Center(child: Text("تنظیمات پیشرفته (بزودی)", style: TextStyle(color: Colors.white54, fontFamily: 'Vazirmatn'))),
    const Center(child: Text("درباره MozLAN", style: TextStyle(color: Colors.white54, fontFamily: 'Vazirmatn'))),
  ];

  @override
  Widget build(BuildContext context) {
    bool isDesktop = MediaQuery.of(context).size.width > 700;

    return Scaffold(
      backgroundColor: AppTheme.backgroundBlack,
      body: Row(
        children: [
          // Sidebar for Desktop
          if (isDesktop) _buildNavigationRail(),
          
          // Main Content
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _pages[_selectedIndex],
            ),
          ),
        ],
      ),
      // Bottom Navigation for Mobile
      bottomNavigationBar: !isDesktop ? _buildBottomBar() : null,
    );
  }

  Widget _buildNavigationRail() {
    return Container(
      width: 100,
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark.withValues(alpha: 0.8),
        border: Border(left: BorderSide(color: AppTheme.primaryYellow.withValues(alpha: 0.1), width: 1)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 40),
          // Logo in Rail
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primaryYellow.withValues(alpha: 0.1),
              border: Border.all(color: AppTheme.primaryYellow.withValues(alpha: 0.2)),
            ),
            child: const Icon(Icons.shield, color: AppTheme.primaryYellow, size: 24),
          ),
          const SizedBox(height: 40),
          _railItem(0, Icons.dashboard_rounded, "داشبورد"),
          _railItem(1, Icons.history_rounded, "تاریخچه"),
          _railItem(2, Icons.settings_suggest_rounded, "تنظیمات"),
          const Spacer(),
          _railItem(3, Icons.info_outline_rounded, "درباره"),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _railItem(int index, IconData icon, String label) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 20),
        color: Colors.transparent,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryYellow.withValues(alpha: 0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppTheme.primaryYellow.withValues(alpha: 0.3) : Colors.transparent,
                ),
              ),
              child: Icon(
                icon,
                color: isSelected ? AppTheme.primaryYellow : Colors.white38,
                size: 28,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppTheme.primaryYellow : Colors.white38,
                fontSize: 10,
                fontFamily: 'Vazirmatn',
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border(top: BorderSide(color: AppTheme.glassBorder, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _bottomItem(0, Icons.dashboard_rounded, "اصلی"),
          _bottomItem(1, Icons.history_rounded, "تاریخچه"),
          _bottomItem(2, Icons.settings_suggest_rounded, "تنظیمات"),
          _bottomItem(3, Icons.info_outline_rounded, "درباره"),
        ],
      ),
    );
  }

  Widget _bottomItem(int index, IconData icon, String label) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? AppTheme.primaryYellow : Colors.white38,
              size: 26,
            ),
            const SizedBox(height: 4),
            if (isSelected)
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: AppTheme.primaryYellow,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
