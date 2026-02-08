import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../services/logger_service.dart';
import 'developer_logs_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final LoggerService _logger = LoggerService();
  bool _developerMode = false;

  @override
  void initState() {
    super.initState();
    _developerMode = _logger.isEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundBlack,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.5),
                  radius: 1.5,
                  colors: [
                    AppTheme.primaryYellow.withValues(alpha: 0.08),
                    AppTheme.backgroundBlack,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      _buildDeveloperSection(),
                      const SizedBox(height: 24),
                      _buildAboutSection(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryYellow.withValues(alpha: 0.2),
                  AppTheme.primaryYellow.withValues(alpha: 0.05),
                ],
              ),
            ),
            child: const Icon(Icons.settings, color: AppTheme.primaryYellow, size: 28),
          ),
          const SizedBox(width: 16),
          const Text(
            "تنظیمات",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontFamily: 'Vazirmatn',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeveloperSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.code, color: AppTheme.primaryYellow.withValues(alpha: 0.8), size: 24),
              const SizedBox(width: 12),
              const Text(
                "حالت توسعه‌دهنده",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildDeveloperToggle(),
          if (_developerMode) ...[
            const SizedBox(height: 16),
            _buildViewLogsButton(),
            const SizedBox(height: 12),
            _buildOpenLogsFolderButton(),
          ],
        ],
      ),
    );
  }

  Widget _buildDeveloperToggle() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _developerMode 
            ? AppTheme.primaryYellow.withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _developerMode 
              ? AppTheme.primaryYellow.withValues(alpha: 0.3)
              : Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "فعال‌سازی لاگ‌گیری",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    fontFamily: 'Vazirmatn',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "ثبت تمام عملیات، خطاها و فعالیت‌های پس‌زمینه",
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.6),
                    fontFamily: 'Vazirmatn',
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _developerMode,
            onChanged: (value) {
              setState(() {
                _developerMode = value;
                if (value) {
                  _logger.enable();
                } else {
                  _logger.disable();
                }
              });
            },
            activeColor: AppTheme.primaryYellow,
            activeTrackColor: AppTheme.primaryYellow.withValues(alpha: 0.3),
          ),
        ],
      ),
    );
  }

  Widget _buildViewLogsButton() {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const DeveloperLogsScreen()),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            const Icon(Icons.terminal, color: AppTheme.primaryYellow, size: 20),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "مشاهده لاگ‌ها",
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.white,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            ),
            Icon(Icons.arrow_back_ios, color: Colors.white.withValues(alpha: 0.5), size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildOpenLogsFolderButton() {
    return InkWell(
      onTap: () async {
        final logsDir = await _logger.getLogsDirectory();
        await Clipboard.setData(ClipboardData(text: logsDir));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "مسیر کپی شد: $logsDir",
                style: const TextStyle(fontFamily: 'Vazirmatn'),
              ),
              backgroundColor: AppTheme.primaryYellow.withValues(alpha: 0.9),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            const Icon(Icons.folder_open, color: AppTheme.primaryYellow, size: 20),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "باز کردن پوشه لاگ‌ها",
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.white,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            ),
            Icon(Icons.copy, color: Colors.white.withValues(alpha: 0.5), size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: AppTheme.primaryYellow.withValues(alpha: 0.8), size: 24),
              const SizedBox(width: 12),
              const Text(
                "درباره",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            "MozLAN v1.0.0",
            style: TextStyle(
              fontSize: 16,
              color: Colors.white70,
              fontFamily: 'Vazirmatn',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "شبکه خصوصی مجازی امن و سریع",
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.5),
              fontFamily: 'Vazirmatn',
            ),
          ),
        ],
      ),
    );
  }
}
