import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../services/logger_service.dart';
import '../services/vpn_service.dart';

class DeveloperLogsScreen extends StatefulWidget {
  const DeveloperLogsScreen({super.key});

  @override
  State<DeveloperLogsScreen> createState() => _DeveloperLogsScreenState();
}

class _DeveloperLogsScreenState extends State<DeveloperLogsScreen> with SingleTickerProviderStateMixin {
  final LoggerService _logger = LoggerService();
  final VpnService _vpnService = VpnService();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _coreScrollController = ScrollController();
  StreamSubscription<LogEntry>? _logSubscription;
  Timer? _statusTimer;
  Timer? _coreLogTimer;
  late TabController _tabController;
  
  // Status Data
  int _connectionState = 0;
  String _selfEndpoint = "";
  int _latency = -1;
  List<int> _trafficStats = [0, 0];
  
  // Core Logs
  String _coreLogs = "";
  int _coreLogCount = 0;
  
  bool _autoScroll = true;
  String _filterLevel = 'all'; // all, info, warning, error, critical

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initLogger();
    _startStatusPolling();
    _startCoreLogPolling();
  }

  void _initLogger() async {
    await _logger.initialize();
    _logger.enable(); // فعال کردن لاگ
    
    _logSubscription = _logger.logStream.listen((entry) {
      if (mounted) {
        setState(() {});
        if (_autoScroll) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
              );
            }
          });
        }
      }
    });
  }
  
  void _startStatusPolling() {
    _statusTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (mounted) {
        setState(() {
          _connectionState = _vpnService.getState();
          _selfEndpoint = _vpnService.getSelfEndpoint();
          _latency = _vpnService.getLatency();
          _trafficStats = _vpnService.getTrafficStats();
        });
      }
    });
  }
  
  void _startCoreLogPolling() {
    _coreLogTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (mounted && _vpnService.isCoreLoggingAvailable) {
        final newCount = _vpnService.getCoreLogCount();
        if (newCount != _coreLogCount) {
          setState(() {
            _coreLogCount = newCount;
            _coreLogs = _vpnService.getCoreLogs();
          });
          
          if (_autoScroll && _coreScrollController.hasClients) {
            Future.delayed(const Duration(milliseconds: 100), () {
              _coreScrollController.animateTo(
                _coreScrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
              );
            });
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _logSubscription?.cancel();
    _statusTimer?.cancel();
    _coreLogTimer?.cancel();
    _scrollController.dispose();
    _coreScrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  String _getStateString(int state) {
    switch (state) {
      case 0: return "قطع | Disconnected";
      case 1: return "در حال اتصال | Connecting";
      case 2: return "متصل | Connected";
      case 3: return "در حال اتصال مجدد | Reconnecting";
      case 4: return "هاست | Hosting";
      case 5: return "حالت دستی آماده | Manual Ready";
      default: return "نامشخص | Unknown ($state)";
    }
  }

  Color _getStateColor(int state) {
    switch (state) {
      case 0: return Colors.red;
      case 1: return Colors.orange;
      case 2: return Colors.greenAccent;
      case 3: return Colors.orange;
      case 4: return AppTheme.primaryYellow;
      case 5: return Colors.blueAccent;
      default: return Colors.grey;
    }
  }
  
  Color _getLevelColor(LogLevel level) {
    switch (level) {
      case LogLevel.debug: return Colors.grey;
      case LogLevel.info: return Colors.blueAccent;
      case LogLevel.warning: return Colors.orange;
      case LogLevel.error: return Colors.red;
      case LogLevel.critical: return Colors.red.shade900;
    }
  }

  List<LogEntry> _getFilteredLogs() {
    if (_filterLevel == 'all') return _logger.logs;
    
    try {
      LogLevel level = LogLevel.values.firstWhere(
        (l) => l.name == _filterLevel,
      );
      return _logger.logs.where((log) => log.level.index >= level.index).toList();
    } catch (e) {
      return _logger.logs;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredLogs = _getFilteredLogs();
    
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Row(
          children: [
            Icon(Icons.terminal, color: AppTheme.primaryYellow),
            const SizedBox(width: 10),
            const Text("Developer Logs", style: TextStyle(
              fontFamily: 'monospace', fontWeight: FontWeight.bold
            )),
            const SizedBox(width: 10),
            // Live indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.fiber_manual_record, color: Colors.white, size: 8),
                  SizedBox(width: 4),
                  Text("LIVE", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Auto Scroll Toggle
          IconButton(
            onPressed: () => setState(() => _autoScroll = !_autoScroll),
            icon: Icon(
              _autoScroll ? Icons.arrow_downward : Icons.pause,
              color: _autoScroll ? AppTheme.primaryYellow : Colors.grey,
            ),
            tooltip: _autoScroll ? "Auto-scroll ON" : "Auto-scroll OFF",
          ),
          
          // Clear Logs
          IconButton(
            onPressed: () {
              _logger.clear();
              _vpnService.clearCoreLogs();
              setState(() {
                _coreLogs = "";
                _coreLogCount = 0;
              });
            },
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: "Clear All Logs",
          ),
          
          // Copy Logs
          IconButton(
            onPressed: () {
              String logsText = "";
              if (_tabController.index == 0) {
                logsText = _logger.logs.map((l) => 
                  "[${l.formattedTime}] [${l.levelString}] [${l.source}] ${l.message}"
                ).join("\n");
              } else {
                logsText = _coreLogs;
              }
              Clipboard.setData(ClipboardData(text: logsText));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text("لاگ‌ها کپی شدند!", style: TextStyle(fontFamily: 'Vazirmatn')),
                  backgroundColor: AppTheme.primaryYellow,
                ),
              );
            },
            icon: const Icon(Icons.copy, color: Colors.white70),
            tooltip: "Copy Logs",
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryYellow,
          labelColor: AppTheme.primaryYellow,
          unselectedLabelColor: Colors.white54,
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.phone_android, size: 16),
                  const SizedBox(width: 6),
                  const Text("Flutter UI"),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text("${_logger.logs.length}", style: const TextStyle(fontSize: 10)),
                  ),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.memory, size: 16),
                  const SizedBox(width: 6),
                  const Text("Go Core"),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _vpnService.isCoreLoggingAvailable ? Colors.greenAccent.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _vpnService.isCoreLoggingAvailable ? "$_coreLogCount" : "N/A", 
                      style: TextStyle(
                        fontSize: 10,
                        color: _vpnService.isCoreLoggingAvailable ? Colors.greenAccent : Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Status Panel
          _buildStatusPanel(),
          
          // Filter Bar (only for Flutter logs)
          if (_tabController.index == 0) _buildFilterBar(),
          
          // Logs Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Flutter UI Logs
                filteredLogs.isEmpty
                  ? _buildEmptyState("لاگی از UI ثبت نشده")
                  : ListView.builder(
                      controller: _scrollController,
                      itemCount: filteredLogs.length,
                      itemBuilder: (context, index) => _buildLogEntry(filteredLogs[index]),
                    ),
                
                // Go Core Logs
                _coreLogs.isEmpty
                  ? _buildEmptyState(_vpnService.isCoreLoggingAvailable 
                      ? "لاگی از Core ثبت نشده\nعملیات اتصال را شروع کنید"
                      : "⚠️ سیستم لاگینگ Core فعال نیست\nلطفاً برنامه را مجدداً build کنید")
                  : _buildCoreLogsView(),
              ],
            ),
          ),
          
          // Quick Actions
          _buildQuickActions(),
        ],
      ),
    );
  }
  
  Widget _buildCoreLogsView() {
    final lines = _coreLogs.split('\n').where((l) => l.isNotEmpty).toList();
    
    return ListView.builder(
      controller: _coreScrollController,
      itemCount: lines.length,
      itemBuilder: (context, index) {
        final line = lines[index];
        return _buildCoreLogLine(line);
      },
    );
  }
  
  Widget _buildCoreLogLine(String line) {
    // Parse log line: [HH:mm:ss.SSS] [LEVEL] [SOURCE] Message | MessageFA
    Color levelColor = Colors.white70;
    String emoji = "";
    
    if (line.contains('[DEBUG]') || line.contains('🔍')) {
      levelColor = Colors.grey;
      emoji = "🔍";
    } else if (line.contains('[INFO]') || line.contains('ℹ️')) {
      levelColor = Colors.blueAccent;
      emoji = "ℹ️";
    } else if (line.contains('[WARN]') || line.contains('⚠️')) {
      levelColor = Colors.orange;
      emoji = "⚠️";
    } else if (line.contains('[ERROR]') || line.contains('❌')) {
      levelColor = Colors.red;
      emoji = "❌";
    } else if (line.contains('[CRIT]') || line.contains('🔥')) {
      levelColor = Colors.red.shade900;
      emoji = "🔥";
    } else if (line.contains('✅')) {
      levelColor = Colors.greenAccent;
      emoji = "✅";
    } else if (line.contains('🥊')) {
      levelColor = Colors.purple;
      emoji = "🥊";
    } else if (line.contains('🔌')) {
      levelColor = Colors.cyan;
      emoji = "🔌";
    }
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: levelColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(6),
        border: Border(left: BorderSide(
          color: levelColor,
          width: 3,
        )),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (emoji.isNotEmpty) ...[
            Text(emoji, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(line, style: TextStyle(
              color: levelColor,
              fontFamily: 'monospace',
              fontSize: 11,
            )),
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatusPanel() {
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _getStateColor(_connectionState).withOpacity(0.5)),
      ),
      child: Column(
        children: [
          // Connection State
          Row(
            children: [
              Container(
                width: 12, height: 12,
                decoration: BoxDecoration(
                  color: _getStateColor(_connectionState),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(
                    color: _getStateColor(_connectionState).withOpacity(0.5),
                    blurRadius: 8,
                  )],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _getStateString(_connectionState),
                  style: TextStyle(
                    color: _getStateColor(_connectionState),
                    fontFamily: 'Vazirmatn',
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                "State: $_connectionState",
                style: const TextStyle(color: Colors.white38, fontFamily: 'monospace', fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(color: Colors.white10, height: 1),
          const SizedBox(height: 8),
          
          // Stats Row
          Row(
            children: [
              _buildStatItem("IP/Port", _selfEndpoint.isEmpty ? "N/A" : _selfEndpoint, Icons.public),
              _buildStatItem("Ping", _latency > 0 ? "${_latency}ms" : "---", Icons.speed),
              _buildStatItem("RX", _formatBytes(_trafficStats[0]), Icons.download),
              _buildStatItem("TX", _formatBytes(_trafficStats[1]), Icons.upload),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatItem(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white38, size: 14),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(
            color: Colors.white, fontFamily: 'monospace', fontSize: 11, fontWeight: FontWeight.bold
          )),
          Text(label, style: const TextStyle(
            color: Colors.white38, fontSize: 10, fontFamily: 'Vazirmatn'
          )),
        ],
      ),
    );
  }
  
  String _formatBytes(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
  
  Widget _buildFilterBar() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildFilterChip('all', 'All'),
          _buildFilterChip('debug', 'Debug', Colors.grey),
          _buildFilterChip('info', 'Info', Colors.blueAccent),
          _buildFilterChip('warning', 'Warning', Colors.orange),
          _buildFilterChip('error', 'Error', Colors.red),
          _buildFilterChip('critical', 'Critical', Colors.red.shade900),
        ],
      ),
    );
  }
  
  Widget _buildFilterChip(String level, String label, [Color? color]) {
    final isSelected = _filterLevel == level;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(
          color: isSelected ? Colors.black : (color ?? Colors.white70),
          fontSize: 11,
        )),
        selected: isSelected,
        selectedColor: color ?? AppTheme.primaryYellow,
        backgroundColor: Colors.white10,
        onSelected: (_) => setState(() => _filterLevel = level),
      ),
    );
  }
  
  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.terminal, size: 60, color: Colors.white10),
          const SizedBox(height: 16),
          Text(message, 
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white38, fontFamily: 'Vazirmatn', fontSize: 14
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildLogEntry(LogEntry entry) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _getLevelColor(entry.level).withOpacity(0.05),
        borderRadius: BorderRadius.circular(6),
        border: Border(left: BorderSide(
          color: _getLevelColor(entry.level),
          width: 3,
        )),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time
          Text(entry.formattedTime, style: TextStyle(
            color: Colors.white38, fontFamily: 'monospace', fontSize: 10,
          )),
          const SizedBox(width: 8),
          
          // Level Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: _getLevelColor(entry.level).withOpacity(0.2),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(entry.levelString, style: TextStyle(
              color: _getLevelColor(entry.level),
              fontFamily: 'monospace',
              fontSize: 9,
              fontWeight: FontWeight.bold,
            )),
          ),
          const SizedBox(width: 8),
          
          // Source
          Text("[${entry.source}]", style: TextStyle(
            color: AppTheme.primaryYellow.withOpacity(0.7),
            fontFamily: 'monospace',
            fontSize: 10,
            fontWeight: FontWeight.bold,
          )),
          const SizedBox(width: 8),
          
          // Message
          Expanded(
            child: Text(entry.message, style: const TextStyle(
              color: Colors.white,
              fontFamily: 'monospace',
              fontSize: 11,
            )),
          ),
        ],
      ),
    );
  }
  
  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black,
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildActionButton("Test Log", Icons.add, () {
              _logger.log('TEST', 'این یک پیام تستی است', LogLevel.info);
            }),
            _buildActionButton("Force Sync", Icons.refresh, () {
              _logger.log('SYNC', 'Connection State: $_connectionState', LogLevel.info);
              _logger.log('SYNC', 'Self Endpoint: $_selfEndpoint', LogLevel.info);
              _logger.log('SYNC', 'Latency: $_latency ms', LogLevel.info);
              _logger.log('SYNC', 'Core Logs: $_coreLogCount entries', LogLevel.info);
            }),
            _buildActionButton("Stop VPN", Icons.stop, () {
              _vpnService.stop();
              _logger.log('VPN', 'VPN manually stopped', LogLevel.warning);
            }),
            _buildActionButton("Refresh Core", Icons.memory, () {
              setState(() {
                _coreLogs = _vpnService.getCoreLogs();
                _coreLogCount = _vpnService.getCoreLogCount();
              });
            }),
          ],
        ),
      ),
    );
  }
  
  Widget _buildActionButton(String label, IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(label, style: const TextStyle(fontSize: 11)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white10,
          foregroundColor: Colors.white70,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      ),
    );
  }
}
