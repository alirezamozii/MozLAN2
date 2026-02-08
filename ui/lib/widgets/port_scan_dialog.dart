import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/vpn_service.dart';

class PortScanDialog extends StatefulWidget {
  final String peerIP;
  final VpnService vpnService;
  final int? initialPort; // پورتی که کاربر وارد کرده
  final bool autoScan; // آیا به صورت خودکار اسکن شود؟
  
const PortScanDialog({
    super.key,
    required this.peerIP,
    required this.vpnService,
    this.initialPort,
    this.autoScan = false,
  });


  @override
  State<PortScanDialog> createState() => _PortScanDialogState();
}

class _PortScanDialogState extends State<PortScanDialog> {
  bool _isScanning = false;
  List<int> _openPorts = [];
  String _status = "آماده برای اسکن";
  
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.backgroundBlack,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.primaryYellow.withOpacity(0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryYellow.withOpacity(0.2),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryYellow.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.radar,
                    color: AppTheme.primaryYellow,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "اسکن پورت",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Vazirmatn',
                        ),
                      ),
                      Text(
                        widget.peerIP,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                          fontFamily: 'Vazirmatn',
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white54),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Status
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  if (_isScanning)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppTheme.primaryYellow),
                      ),
                    )
                  else
                    Icon(
                      _openPorts.isEmpty ? Icons.search : Icons.check_circle,
                      color: _openPorts.isEmpty 
                          ? Colors.white54 
                          : AppTheme.primaryYellow,
                      size: 20,
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _status,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontFamily: 'Vazirmatn',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Open Ports List
            if (_openPorts.isNotEmpty)
              Container(
                constraints: const BoxConstraints(maxHeight: 200),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryYellow.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.primaryYellow.withOpacity(0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "پورت‌های باز (${_openPorts.length})",
                      style: const TextStyle(
                        color: AppTheme.primaryYellow,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Vazirmatn',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _openPorts.length,
                        itemBuilder: (context, index) {
                          final port = _openPorts[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.primaryYellow,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  "پورت $port",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontFamily: 'Vazirmatn',
                                  ),
                                ),
                                const Spacer(),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(context, port);
                                  },
                                  child: const Text(
                                    "استفاده",
                                    style: TextStyle(
                                      color: AppTheme.primaryYellow,
                                      fontFamily: 'Vazirmatn',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            
            const SizedBox(height: 24),
            
            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isScanning ? null : _quickScan,
                    icon: const Icon(Icons.flash_on),
                    label: const Text(
                      "اسکن سریع",
                      style: TextStyle(fontFamily: 'Vazirmatn'),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: BorderSide(
                        color: Colors.white.withOpacity(0.2),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isScanning ? null : _fullScan,
                    icon: const Icon(Icons.search),
                    label: const Text(
                      "اسکن کامل",
                      style: TextStyle(fontFamily: 'Vazirmatn'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryYellow,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Future<void> _quickScan() async {
    setState(() {
      _isScanning = true;
      _status = "در حال اسکن سریع...";
      _openPorts.clear();
    });
    
    try {
      // Call Go function for quick scan
      final count = widget.vpnService.quickScanPorts(widget.peerIP);
      
      // Get the list of open ports
      final portsStr = widget.vpnService.getOpenPorts(widget.peerIP);
      if (portsStr.isNotEmpty) {
        _openPorts = portsStr.split(',').map((e) => int.parse(e)).toList();
      }
      
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _status = count > 0 
            ? "$count پورت باز پیدا شد ✅"
            : "هیچ پورت بازی پیدا نشد ❌";
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _status = "خطا در اسکن: $e";
      });
    }
  }
  
  Future<void> _fullScan() async {
    setState(() {
      _isScanning = true;
      _status = "در حال اسکن کامل... (ممکنه چند ثانیه طول بکشه)";
      _openPorts.clear();
    });
    
    try {
      // Call Go function for full scan
      final count = widget.vpnService.scanPeerPorts(widget.peerIP);
      
      // Get the list of open ports
      final portsStr = widget.vpnService.getOpenPorts(widget.peerIP);
      if (portsStr.isNotEmpty) {
        _openPorts = portsStr.split(',').map((e) => int.parse(e)).toList();
      }
      
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _status = count > 0 
            ? "$count پورت باز پیدا شد ✅"
            : "هیچ پورت بازی پیدا نشد ❌";
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _status = "خطا در اسکن: $e";
      });
    }
  }
}

