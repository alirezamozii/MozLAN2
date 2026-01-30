import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../services/vpn_service.dart';
import '../widgets/port_scan_dialog.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

enum DashboardState { idle, hosting, joining, manual, connected }

class _DashboardScreenState extends State<DashboardScreen> with TickerProviderStateMixin {
  final VpnService _vpnService = VpnService();
  DashboardState _state = DashboardState.idle;
  
  // Data
  String mozID = "A4-92X"; 
  String roomCode = "";
  String joinInput = "";
  String ping = "---";
  String traffic = "? KB/s";
  String uploadSpeed = "? KB/s";
  String downloadSpeed = "? KB/s";
  String connectionTime = "00:00:00";
  
  // Manual Mode Data
  String myManualIP = "Loading...";
  TextEditingController manualPeerIPCtrl = TextEditingController();
  TextEditingController manualPeerPortCtrl = TextEditingController();

  Timer? _statusTimer;
  Timer? _connectionTimeTimer;
  DateTime? _connectionStartTime;
  late AnimationController _radarController;
  late AnimationController _pulseController;
  late AnimationController _ringController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    
    // Radar Animation for hosting
    _radarController = AnimationController(
       vsync: this, duration: const Duration(seconds: 4)
    )..repeat();
    
    // Pulse Animation for main button
    _pulseController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2000)
    )..repeat(reverse: true);
    
    _pulseAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut)
    );
    
    // Ring Animation
    _ringController = AnimationController(
      vsync: this, duration: const Duration(seconds: 12)
    )..repeat();

    _statusTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      _syncState();
    });
  }

  @override
  void dispose() {
    _radarController.dispose();
    _pulseController.dispose();
    _ringController.dispose();
    _statusTimer?.cancel();
    _connectionTimeTimer?.cancel();
    manualPeerIPCtrl.dispose();
    manualPeerPortCtrl.dispose();
    super.dispose();
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '${_toPersianDigits(bytes.toString())} B';
    if (bytes < 1024 * 1024) return '${_toPersianDigits((bytes / 1024).toStringAsFixed(1))} KB';
    return '${_toPersianDigits((bytes / (1024 * 1024)).toStringAsFixed(1))} MB';
  }
  
  String _toPersianDigits(String input) {
    const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const persian = ['?', '?', '?', '?', '?', '?', '?', '?', '?', '?'];
    String output = input;
    for (int i = 0; i < 10; i++) {
      output = output.replaceAll(english[i], persian[i]);
    }
    return output;
  }

  void _syncState() {
    final coreState = _vpnService.getState();
    
    // Update Traffic Stats if connected
    if (coreState == 2) {
      final stats = _vpnService.getTrafficStats();
      final rx = stats[0];
      final tx = stats[1];
      final latency = _vpnService.getLatency();
      setState(() {
        downloadSpeed = _formatBytes(rx);
        uploadSpeed = _formatBytes(tx);
        // Show real ping if available, otherwise show "????"
        ping = latency > 0 ? "${_toPersianDigits(latency.toString())} ms" : "????";
      });
    }

    if (coreState == 2 && _state != DashboardState.connected) {
      _connectionStartTime = DateTime.now();
      _startConnectionTimer();
      setState(() {
        _state = DashboardState.connected;
      });
    } else if (coreState == 0 && _state == DashboardState.connected) {
      _connectionTimeTimer?.cancel();
      setState(() {
        _state = DashboardState.idle;
      });
    }
  }
  
  void _startConnectionTimer() {
    _connectionTimeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_connectionStartTime != null) {
        final duration = DateTime.now().difference(_connectionStartTime!);
        final hours = duration.inHours.toString().padLeft(2, '0');
        final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
        final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
        setState(() {
          connectionTime = _toPersianDigits('$hours:$minutes:$seconds');
        });
      }
    });
  }

  void _startHosting() {
    final code = (1000 + Random().nextInt(9000)).toString();
    setState(() {
      _state = DashboardState.hosting;
      roomCode = code;
      myManualIP = "در حال دریافت..."; // Reset to loading
    });
    _vpnService.hostRoom(code);
    
    // Poll for Self Endpoint until we get it (check every 500ms for up to 10 seconds)
    int attempts = 0;
    Timer.periodic(const Duration(milliseconds: 500), (timer) {
        attempts++;
        if (_state != DashboardState.hosting || attempts > 20) {
           timer.cancel();
           return;
        }
        
        String endpoint = _vpnService.getSelfEndpoint();
        if (endpoint.isNotEmpty) {
           setState(() {
               myManualIP = endpoint;
           });
           timer.cancel();
        }
    });
  }

  void _startJoining() {
    setState(() {
      _state = DashboardState.joining;
      joinInput = "";
      myManualIP = "در حال دریافت..."; // Reset to loading
    });
    
    // We need to start the join process to get our IP/Port
    // But we don't have the room code yet, so we just prepare
    // The actual join will happen in _confirmJoin()
    // For now, we just poll to see if IP becomes available
    int attempts = 0;
    Timer.periodic(const Duration(milliseconds: 500), (timer) {
        attempts++;
        if (_state != DashboardState.joining || attempts > 20) {
           timer.cancel();
           return;
        }
        
        String endpoint = _vpnService.getSelfEndpoint();
        if (endpoint.isNotEmpty) {
           setState(() {
               myManualIP = endpoint;
           });
           timer.cancel();
        }
    });
  }
  
  void _startManual() {
    setState(() {
      _state = DashboardState.manual;
      myManualIP = "?? ??? ??????...";
    });
    // Async call to not block UI
    Future.delayed(Duration.zero, () {
      String ipPort = _vpnService.startManualMode();
      setState(() {
        myManualIP = ipPort;
      });
    });
  }
  
  void _connectManual() {
    final ip = manualPeerIPCtrl.text;
    final port = int.tryParse(manualPeerPortCtrl.text) ?? 0;
    if (ip.isNotEmpty && port > 0) {
      _vpnService.finalizeManual(ip, port);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("?? ??? ?????..."),
          backgroundColor: AppTheme.primaryYellow.withValues(alpha: 0.9),
        )
      );
    }
  }

  void _confirmJoin() {
    if (joinInput.length == 4) {
      _vpnService.joinRoom(joinInput);
      
      // After joining, poll for IP/Port (in case it wasn't available before)
      setState(() {
        myManualIP = "در حال دریافت...";
      });
      
      int attempts = 0;
      Timer.periodic(const Duration(milliseconds: 500), (timer) {
          attempts++;
          if (_state != DashboardState.joining || attempts > 20) {
             timer.cancel();
             return;
          }
          
          String endpoint = _vpnService.getSelfEndpoint();
          if (endpoint.isNotEmpty) {
             setState(() {
                 myManualIP = endpoint;
             });
             timer.cancel();
          }
      });
    }
  }

  void _cancel() {
    _vpnService.stop();
    setState(() {
      _state = DashboardState.idle;
      joinInput = "";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundBlack,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // Premium Gradient Background
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.5),
                  radius: 1.5,
                  colors: [
                    AppTheme.primaryYellow.withValues(alpha: 0.08),
                    AppTheme.backgroundBlack,
                    AppTheme.backgroundBlack,
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),
          ),
          
          // Grid Pattern Overlay
          Positioned.fill(
            child: CustomPaint(
              painter: GridPatternPainter(),
            ),
          ),
          
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 700) {
                  return _buildDesktopLayout();
                } else {
                  return _buildMobileLayout();
                }
              },
            ),
          ),
          
          // Cancel Button (Floating) - Only for Mobile or specific states
          if (_state != DashboardState.idle && _state != DashboardState.connected && MediaQuery.of(context).size.width <= 700) 
            Positioned(
              bottom: 30,
              left: 0, right: 0,
              child: Center(
                child: TextButton.icon(
                  onPressed: _cancel,
                  icon: const Icon(Icons.close, color: Colors.white38),
                  label: const Text("???", style: TextStyle(color: Colors.white38, fontFamily: 'Vazirmatn')),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: Center(child: _buildMainContent()),
          ),
          if (_state == DashboardState.idle) _buildCommandDeck(),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Row(
        children: [
          // Left Panel: Status & Visuals
          Expanded(
            flex: 4,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.02),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo/Header area for Desktop
                  _buildHeader(),
                  const Spacer(),
                  // The Radar/Status content
                  _buildMainContent(),
                  const Spacer(),
                ],
              ),
            ),
          ),
          const SizedBox(width: 32),
          // Right Panel: Controls & Interactions
          Expanded(
            flex: 4,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_state == DashboardState.idle) 
                  Expanded(child: Center(child: _buildCommandDeck()))
                else
                   // If not idle, we might show tips or chat in future. For now, show Cancel button nicely
                   Column(
                     children: [
                       const Spacer(),
                       if (_state != DashboardState.connected)
                        Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          child: InkWell(
                            onTap: _cancel,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.close, color: Colors.white70),
                                  SizedBox(width: 8),
                                  Text("??? ??????", style: TextStyle(
                                    color: Colors.white70, fontFamily: 'Vazirmatn'
                                  )),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                     ],
                   )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    bool isSecured = _state == DashboardState.connected;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Logo
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryYellow.withValues(alpha: 0.2),
                          AppTheme.primaryYellow.withValues(alpha: 0.05),
                        ],
                      ),
                    ),
                    child: const Icon(Icons.shield, color: AppTheme.primaryYellow, size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Text("MOZLAN", style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w900, 
                    letterSpacing: 4, color: Colors.white)
                  ),
                ],
              ),
              
              // User Badge
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.fingerprint, size: 16, color: AppTheme.primaryYellow.withValues(alpha: 0.8)),
                        const SizedBox(width: 8),
                        Text(mozID, style: const TextStyle(
                          fontFamily: 'Courier', fontWeight: FontWeight.bold, 
                          color: Colors.white70, fontSize: 12, letterSpacing: 1
                        )),
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),
          const SizedBox(height: 16),
          
          // Status Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: (isSecured ? AppTheme.primaryYellow : Colors.red).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: (isSecured ? AppTheme.primaryYellow : Colors.red).withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(
                    color: isSecured ? AppTheme.primaryYellow : Colors.red,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(
                      color: (isSecured ? AppTheme.primaryYellow : Colors.red).withValues(alpha: 0.6), 
                      blurRadius: 10,
                      spreadRadius: 2,
                    )]
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  isSecured ? "??? | SECURED" : "??? | DISCONNECTED",
                  style: TextStyle(
                    color: isSecured ? AppTheme.primaryYellow : Colors.white60,
                    fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.bold,
                    fontFamily: 'Vazirmatn'
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    switch (_state) {
      case DashboardState.idle:
        return _buildIdleView();
        
      case DashboardState.hosting:
        return _buildHostingView();

      case DashboardState.joining:
        return _buildJoiningView();
      
      case DashboardState.manual:
        return _buildManualView();

      case DashboardState.connected:
        return _buildConnectedView();
    }
  }
  
  Widget _buildIdleView() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Opacity(
          opacity: _pulseAnim.value,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  // Outer Ring Animation
                  AnimatedBuilder(
                    animation: _ringController,
                    builder: (context, child) {
                      return Transform.rotate(
                        angle: _ringController.value * 2 * pi,
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SweepGradient(
                              colors: [
                                Colors.transparent,
                                AppTheme.primaryYellow.withValues(alpha: 0.3),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  
                  // Inner Shield Icon
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.03),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: const Icon(Icons.shield_outlined, size: 50, color: Colors.white10),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Text(
                "????? ?????",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3),
                  fontSize: 18,
                  fontFamily: 'Vazirmatn'
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildHostingView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Radar Animation
        SizedBox(
          width: 220, height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Rings
              ...List.generate(3, (i) => Container(
                width: 180 - (i * 40),
                height: 180 - (i * 40),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.primaryYellow.withValues(alpha: 0.2 - (i * 0.05)),
                    width: 1.5,
                  ),
                ),
              )),
              
              // Rotating Sweep
              AnimatedBuilder(
                animation: _radarController,
                builder: (context, _) {
                  return Transform.rotate(
                    angle: _radarController.value * 2 * pi,
                    child: Container(
                      width: 180, height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          startAngle: 0,
                          endAngle: pi / 2,
                          colors: [
                            AppTheme.primaryYellow.withValues(alpha: 0.5),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              
              // Center Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.backgroundBlack,
                  border: Border.all(color: AppTheme.primaryYellow.withValues(alpha: 0.5)),
                ),
                child: const Icon(Icons.wifi_tethering, size: 32, color: AppTheme.primaryYellow),
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        
        // Host IP Display
        if (myManualIP != "Loading..." && myManualIP != "")
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
               mainAxisSize: MainAxisSize.min,
               children: [
                  const Icon(Icons.public, color: AppTheme.primaryYellow, size: 16),
                  const SizedBox(width: 8),
                  Text(myManualIP, style: const TextStyle(
                      color: Colors.white70, fontFamily: 'Courier', fontSize: 13, fontWeight: FontWeight.bold
                  )),
               ]
            )
          ),
        const SizedBox(height: 30),
        const Text("???? ????? ??", style: TextStyle(
          color: Colors.white54, letterSpacing: 2, fontFamily: 'Vazirmatn'
        )),
        const SizedBox(height: 12),
        
        // Room Code Display with Copy Button
        GestureDetector(
          onTap: () {
            Clipboard.setData(ClipboardData(text: roomCode));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 18),
                    SizedBox(width: 10),
                    Text("?? ??? ??! ?", style: TextStyle(fontFamily: 'Vazirmatn')),
                  ],
                ),
                backgroundColor: AppTheme.primaryYellow.withValues(alpha: 0.9),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
              )
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.primaryYellow.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.primaryYellow.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_toPersianDigits(roomCode), style: const TextStyle(
                  fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white, 
                  letterSpacing: 15, fontFamily: 'Courier'
                )),
                const SizedBox(width: 16),
                Icon(Icons.copy, color: AppTheme.primaryYellow.withValues(alpha: 0.7), size: 24),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text("???? ??? ???? ????", style: TextStyle(
          color: Colors.white.withValues(alpha: 0.3), fontSize: 11, fontFamily: 'Vazirmatn'
        )),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 8, height: 8,
              decoration: BoxDecoration(
                color: AppTheme.primaryYellow,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: AppTheme.primaryYellow.withValues(alpha: 0.5), blurRadius: 10)]
              ),
            ),
            const SizedBox(width: 10),
            const Text("?? ?????? ??????...", style: TextStyle(
              color: AppTheme.primaryYellow, fontFamily: 'Vazirmatn', fontSize: 14
            )),
          ],
        ),
      ],
    );
  }

  Widget _buildJoiningView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text("کد اتاق را وارد کنید", style: TextStyle(
          color: Colors.white54, fontFamily: 'Vazirmatn', fontSize: 16
        )),
        const SizedBox(height: 24),
        
        // Code Display
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Text(
            _toPersianDigits(joinInput.padRight(4, '●')), 
            style: const TextStyle(
              fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white, 
              letterSpacing: 20, fontFamily: 'Courier'
            )
          ),
        ),
        
        // My IP Display (same as Host)
        const SizedBox(height: 15),
        if (myManualIP != "در حال دریافت..." && myManualIP.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
               mainAxisSize: MainAxisSize.min,
               children: [
                  const Icon(Icons.public, color: AppTheme.primaryYellow, size: 16),
                  const SizedBox(width: 8),
                  Text(myManualIP, style: const TextStyle(
                      color: Colors.white70, fontFamily: 'Courier', fontSize: 13, fontWeight: FontWeight.bold
                  )),
               ]
            )
          ),
        
        const SizedBox(height: 30),
        
        // Connect Button - Only show when 4 digits entered
        if (joinInput.length == 4)
          Container(
            width: 200,
            margin: const EdgeInsets.only(bottom: 20),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryYellow,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              onPressed: _confirmJoin,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.link, size: 20),
                  SizedBox(width: 10),
                  Text("اتصال", style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Vazirmatn'
                  )),
                ],
              )
            ),
          ),
        
        const SizedBox(height: 10),
        _buildNumpad(),
      ],
    );
  }
  
  Widget _buildManualView() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primaryYellow.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Text("???? ???? | MANUAL", style: TextStyle(
              color: AppTheme.primaryYellow, fontWeight: FontWeight.bold, 
              letterSpacing: 2, fontFamily: 'Vazirmatn', fontSize: 12
            )),
          ),
          const SizedBox(height: 24),
          
          // My Address Card
          GestureDetector(
            onTap: () {
              if (myManualIP != "?? ??? ??????..." && myManualIP != "ERROR") {
                Clipboard.setData(ClipboardData(text: myManualIP));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.white, size: 18),
                        SizedBox(width: 10),
                        Text("???? ??? ??! ?", style: TextStyle(fontFamily: 'Vazirmatn')),
                      ],
                    ),
                    backgroundColor: AppTheme.primaryYellow.withValues(alpha: 0.9),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                  )
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryYellow.withValues(alpha: 0.1),
                    AppTheme.primaryYellow.withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.primaryYellow.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.location_on, color: AppTheme.primaryYellow, size: 18),
                      SizedBox(width: 8),
                      Text("???? ??? (???? ??? ???? ????):", style: TextStyle(
                        color: Colors.white70, fontFamily: 'Vazirmatn', fontSize: 13
                      )),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(myManualIP, style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Courier'
                      )),
                      const SizedBox(width: 12),
                      Icon(Icons.copy, color: AppTheme.primaryYellow.withValues(alpha: 0.7), size: 20),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, color: Colors.greenAccent, size: 14),
                        SizedBox(width: 6),
                        Text("???? ??? | Keep-Alive ????", style: TextStyle(
                          color: Colors.greenAccent, fontSize: 10, fontFamily: 'Vazirmatn'
                        )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),
          
          // Peer Input Fields
          _buildGlassTextField(
            controller: manualPeerIPCtrl, 
            label: "????? ????", 
            hint: "????: 185.220.x.x",
            icon: Icons.computer
          ),
          const SizedBox(height: 16),
          _buildGlassTextField(
            controller: manualPeerPortCtrl, 
            label: "پورت پیر", 
            hint: "مثال: 51820",
            icon: Icons.numbers,
            isNumber: true
          ),
          const SizedBox(height: 16),
          
          // Port Scan Button
          OutlinedButton.icon(
            onPressed: () async {
              final ip = manualPeerIPCtrl.text.trim();
              if (ip.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text("لطفا ابتدا IP پیر را وارد کنید", 
                      style: TextStyle(fontFamily: 'Vazirmatn')),
                    backgroundColor: Colors.red.withValues(alpha: 0.9),
                  )
                );
                return;
              }
              
              // Import the dialog
              final selectedPort = await showDialog<int>(
                context: context,
                builder: (context) => PortScanDialog(
                  peerIP: ip,
                  vpnService: _vpnService,
                ),
              );
              
              if (selectedPort != null) {
                setState(() {
                  manualPeerPortCtrl.text = selectedPort.toString();
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("پورت $selectedPort انتخاب شد ✅", 
                      style: const TextStyle(fontFamily: 'Vazirmatn')),
                    backgroundColor: AppTheme.primaryYellow.withValues(alpha: 0.9),
                  )
                );
              }
            },
            icon: const Icon(Icons.radar),
            label: const Text("اسکن پورت‌ها", 
              style: TextStyle(fontFamily: 'Vazirmatn')),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryYellow,
              side: BorderSide(color: AppTheme.primaryYellow.withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          // Connect Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryYellow,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              onPressed: _connectManual,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.link),
                  SizedBox(width: 10),
                  Text("????? ?? ????", style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Vazirmatn'
                  )),
                ],
              )
            ),
          )
        ],
      ),
    );
  }

  Widget _buildGlassTextField({
    required TextEditingController controller, 
    required String label, 
    required String hint,
    required IconData icon,
    bool isNumber = false,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white, fontFamily: 'Courier'),
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            labelStyle: const TextStyle(color: Colors.white54, fontFamily: 'Vazirmatn'),
            hintStyle: const TextStyle(color: Colors.white24),
            prefixIcon: Icon(icon, color: AppTheme.primaryYellow.withValues(alpha: 0.7)),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            enabledBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: Colors.white10), 
              borderRadius: BorderRadius.circular(16)
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: AppTheme.primaryYellow), 
              borderRadius: BorderRadius.circular(16)
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConnectedView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Connection Time
        Text(connectionTime, style: const TextStyle(
          fontSize: 56, fontWeight: FontWeight.bold, color: Colors.white,
          letterSpacing: 4, fontFamily: 'Vazirmatn'
        )),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.greenAccent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock, color: Colors.greenAccent, size: 16),
              SizedBox(width: 8),
              Text("???? ?????? ??", style: TextStyle(
                color: Colors.greenAccent, fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold
              )),
            ],
          ),
        ),
        const SizedBox(height: 50),
        
        // Stats Cards
        Row(
          children: [
            Expanded(child: _buildStatTile(
              icon: Icons.download, 
              label: "??????", 
              value: downloadSpeed,
              color: Colors.cyanAccent
            )),
            const SizedBox(width: 12),
            Expanded(child: _buildStatTile(
              icon: Icons.upload, 
              label: "?????", 
              value: uploadSpeed,
              color: AppTheme.primaryYellow
            )),
          ],
        ),
        const SizedBox(height: 50),
        
        // Disconnect Button
        SizedBox(
          width: 180,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.withValues(alpha: 0.15),
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            onPressed: _cancel,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.power_settings_new, size: 20),
                SizedBox(width: 8),
                Text("??? ?????", style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold)),
              ],
            )
          ),
        )
      ],
    );
  }
  
  Widget _buildStatTile({
    required IconData icon, 
    required String label, 
    required String value,
    required Color color,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 12),
              Text(label, style: const TextStyle(
                color: Colors.white54, fontSize: 12, fontFamily: 'Vazirmatn'
              )),
              const SizedBox(height: 6),
              Text(value, style: const TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Vazirmatn'
              )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommandDeck() {
    return Container(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 70,
            child: Row(
              children: [
                Expanded(
                  child: _buildMainButton("??????", Icons.wifi_tethering, true, _startHosting),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildMainButton("?????", Icons.login, false, _startJoining),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: _startManual,
            icon: const Icon(Icons.settings_ethernet, color: Colors.white24, size: 16),
            label: const Text("????? ???? (??????? ???)", style: TextStyle(
              color: Colors.white24, fontSize: 11, fontFamily: 'Vazirmatn'
            )),
          )
        ],
      ),
    );
  }

  Widget _buildMainButton(String label, IconData icon, bool filled, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: filled ? AppTheme.primaryYellow : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primaryYellow, width: 2),
            boxShadow: filled ? [
              BoxShadow(color: AppTheme.primaryYellow.withValues(alpha: 0.3), blurRadius: 20, spreadRadius: 0)
            ] : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: filled ? Colors.black : AppTheme.primaryYellow, size: 22),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: filled ? Colors.black : AppTheme.primaryYellow,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumpad() {
    return SizedBox(
      width: 280,
      child: GridView.count(
        shrinkWrap: true,
        crossAxisCount: 3,
        childAspectRatio: 1.3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          ...List.generate(9, (i) => _buildNumKey("${i + 1}")),
          const SizedBox(),
          _buildNumKey("0"),
          _buildBackspaceKey(),
        ],
      ),
    );
  }

  Widget _buildNumKey(String num) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (joinInput.length < 4) {
            setState(() => joinInput += num);
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white.withValues(alpha: 0.05),
            border: Border.all(color: Colors.white10),
          ),
          child: Center(
            child: Text(_toPersianDigits(num), style: const TextStyle(
              fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold
            )),
          ),
        ),
      ),
    );
  }
  
  Widget _buildBackspaceKey() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (joinInput.isNotEmpty) {
            setState(() => joinInput = joinInput.substring(0, joinInput.length - 1));
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.red.withValues(alpha: 0.1),
            border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
          ),
          child: const Center(
            child: Icon(Icons.backspace_outlined, color: Colors.red, size: 24),
          ),
        ),
      ),
    );
  }
}

// Grid Pattern Painter
class GridPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.02)
      ..strokeWidth = 0.5;
    
    const spacing = 30.0;
    
    // Vertical lines
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    
    // Horizontal lines  
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
