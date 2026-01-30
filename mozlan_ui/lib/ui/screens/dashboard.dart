import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../widgets/cyber_button.dart';
import '../widgets/stat_card.dart';
import 'host_overlay.dart';
import 'join_overlay.dart';
import 'settings.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _showHost = false;
  bool _showJoin = false;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: MozStyles.matteBlack,
          appBar: AppBar(
            title: const Text('MOZLAN V1.0'),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined, color: MozStyles.electricYellow),
                onPressed: () {
                  Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (_) => const SettingsScreen())
                  );
                },
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              children: [
                // Header Status
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white12),
                    color: Colors.white.withValues(alpha: 0.02),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          color: MozStyles.dangerRed,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: MozStyles.dangerRed, blurRadius: 8),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'وضعیت: قطع', // Status: Disconnected
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'IP: ---.---.---.---',
                            style: TextStyle(color: Colors.white38, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // Stats Grid
                const Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'پینگ (Ping)',
                        value: '-- ms',
                        icon: Icons.network_check,
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: StatCard(
                        label: 'پکت لاس',
                        value: '-- %',
                        icon: Icons.error_outline,
                        valueColor: MozStyles.dangerRed,
                      ),
                    ),
                  ],
                ),
                
                const Spacer(),
                
                // Action Buttons
                SizedBox(
                  width: double.infinity,
                  child: Column(
                    children: [
                       CyberButton(
                        label: 'ایجاد اتاق (HOST)',
                        icon: Icons.cell_tower,
                        onPressed: () {
                          setState(() => _showHost = true);
                        },
                      ),
                      const SizedBox(height: 16),
                       CyberButton(
                        label: 'اتصال به اتاق (JOIN)',
                        isPrimary: false,
                        icon: Icons.link,
                        onPressed: () {
                          setState(() => _showJoin = true);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
        
        // Overlays
        if (_showHost)
          HostOverlay(onClose: () => setState(() => _showHost = false)),
          
        if (_showJoin)
          JoinOverlay(onClose: () => setState(() => _showJoin = false)),
      ],
    );
  }
}
