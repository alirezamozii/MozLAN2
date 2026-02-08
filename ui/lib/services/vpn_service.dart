import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'logger_service.dart';

// Typedefs
typedef InitInfoFunc = Void Function();
typedef InitInfo = void Function();

typedef StartAndroidVPNFunc = Int32 Function(Int32 fd);
typedef StartAndroidVPN = int Function(int fd);

typedef GetVirtualIPFunc = Pointer<Utf8> Function();
typedef GetVirtualIP = Pointer<Utf8> Function();

typedef StartHostFunc = Void Function(Pointer<Utf8> code);
typedef StartHost = void Function(Pointer<Utf8> code);

typedef StartJoinFunc = Void Function(Pointer<Utf8> code);
typedef StartJoin = void Function(Pointer<Utf8> code);

typedef StartManualModeFunc = Pointer<Utf8> Function();
typedef StartManualMode = Pointer<Utf8> Function();

typedef FinalizeManualFunc = Void Function(Pointer<Utf8> ip, Int32 port);
typedef FinalizeManual = void Function(Pointer<Utf8> ip, int port);

typedef StopConnectionFunc = Void Function();
typedef StopConnection = void Function();

typedef GetConnectionStateFunc = Int32 Function();
typedef GetConnectionState = int Function();

typedef GetTrafficStatsFunc = Void Function(Pointer<Int64> rx, Pointer<Int64> tx);
typedef GetTrafficStats = void Function(Pointer<Int64> rx, Pointer<Int64> tx);

typedef FreeCStringFunc = Void Function(Pointer<Utf8> s);
typedef FreeCString = void Function(Pointer<Utf8> s);

typedef GetLatencyFunc = Int64 Function();
typedef GetLatency = int Function();

typedef GetSelfEndpointFunc = Pointer<Utf8> Function();
typedef GetSelfEndpoint = Pointer<Utf8> Function();

typedef ScanPeerPortsFunc = Int32 Function(Pointer<Utf8> ip);
typedef ScanPeerPorts = int Function(Pointer<Utf8> ip);

typedef QuickScanPortsFunc = Int32 Function(Pointer<Utf8> ip);
typedef QuickScanPorts = int Function(Pointer<Utf8> ip);

typedef GetOpenPortsFunc = Pointer<Utf8> Function(Pointer<Utf8> ip);
typedef GetOpenPorts = Pointer<Utf8> Function(Pointer<Utf8> ip);

// Core Logging Functions
typedef GetCoreLogsFunc = Pointer<Utf8> Function();
typedef GetCoreLogs = Pointer<Utf8> Function();

typedef GetLatestCoreLogsFunc = Pointer<Utf8> Function(Int32 count);
typedef GetLatestCoreLogs = Pointer<Utf8> Function(int count);

typedef GetCoreLogCountFunc = Int32 Function();
typedef GetCoreLogCount = int Function();

typedef ClearCoreLogsFunc = Void Function();
typedef ClearCoreLogs = void Function();

class VpnService {
  static final VpnService _instance = VpnService._internal();
  factory VpnService() => _instance;

  final LoggerService _logger = LoggerService();
  
  late DynamicLibrary _dylib;
  late InitInfo _initInfo;
  late StartHost _startHost;
  late StartJoin _startJoin;
  late StartManualMode _startManualMode;
  late FinalizeManual _finalizeManual;
  late StopConnection _stopConnection;
  late GetConnectionState _getConnectionState;
  late GetTrafficStats _getTrafficStats;
  late FreeCString _freeCString;
  late GetLatency _getLatency;
  late GetSelfEndpoint _getSelfEndpoint;
  late ScanPeerPorts _scanPeerPorts;
  late QuickScanPorts _quickScanPorts;
  late GetOpenPorts _getOpenPorts;
  
  late StartAndroidVPN _startAndroidVPN;
  late GetVirtualIP _getVirtualIP;

  static const MethodChannel _channel = MethodChannel('com.example.mozlan_ui/vpn');

  // Core Logging
  GetCoreLogs? _getCoreLogs;
  GetLatestCoreLogs? _getLatestCoreLogs;
  GetCoreLogCount? _getCoreLogCount;
  ClearCoreLogs? _clearCoreLogs;

  bool _isInitialized = false;

  VpnService._internal() {
    _loadLibrary();
  }

  void _loadLibrary() {
    try {
      if (Platform.isWindows) {
        _logger.log('VPN', 'Loading mozlan_core.dll', LogLevel.info);
        _dylib = DynamicLibrary.open('mozlan_core.dll');
      } else if (Platform.isAndroid) {
        _logger.log('VPN', 'Loading libmozlan_core.so', LogLevel.info);
        _dylib = DynamicLibrary.open('libmozlan_core.so');
      } else {
        _logger.log('VPN', 'Unsupported platform: ${Platform.operatingSystem}', LogLevel.error);
        return;
      }

      _initInfo = _dylib.lookup<NativeFunction<InitInfoFunc>>('InitInfo').asFunction();
      _startHost = _dylib.lookup<NativeFunction<StartHostFunc>>('StartHost').asFunction();
      _startJoin = _dylib.lookup<NativeFunction<StartJoinFunc>>('StartJoin').asFunction();
      _startManualMode = _dylib.lookup<NativeFunction<StartManualModeFunc>>('StartManualMode').asFunction();
      _finalizeManual = _dylib.lookup<NativeFunction<FinalizeManualFunc>>('FinalizeManual').asFunction();
      _stopConnection = _dylib.lookup<NativeFunction<StopConnectionFunc>>('StopConnection').asFunction();
      _getConnectionState = _dylib.lookup<NativeFunction<GetConnectionStateFunc>>('GetConnectionState').asFunction();
      _getTrafficStats = _dylib.lookup<NativeFunction<GetTrafficStatsFunc>>('GetTrafficStats').asFunction();
      _freeCString = _dylib.lookup<NativeFunction<FreeCStringFunc>>('FreeCString').asFunction();
      _getLatency = _dylib.lookup<NativeFunction<GetLatencyFunc>>('GetLatency').asFunction();
      _getSelfEndpoint = _dylib.lookup<NativeFunction<GetSelfEndpointFunc>>('GetSelfEndpoint').asFunction();
      _scanPeerPorts = _dylib.lookup<NativeFunction<ScanPeerPortsFunc>>('ScanPeerPorts').asFunction();
      _quickScanPorts = _dylib.lookup<NativeFunction<QuickScanPortsFunc>>('QuickScanPorts').asFunction();
      _getOpenPorts = _dylib.lookup<NativeFunction<GetOpenPortsFunc>>('GetOpenPorts').asFunction();

      if (Platform.isAndroid) {
        _startAndroidVPN = _dylib.lookup<NativeFunction<StartAndroidVPNFunc>>('StartAndroidVPN').asFunction();
        _getVirtualIP = _dylib.lookup<NativeFunction<GetVirtualIPFunc>>('GetVirtualIP').asFunction();
      }
      
      // Core Logging - Optional (may not exist in older builds)
      try {
        _getCoreLogs = _dylib.lookup<NativeFunction<GetCoreLogsFunc>>('GetCoreLogs').asFunction();
        _getLatestCoreLogs = _dylib.lookup<NativeFunction<GetLatestCoreLogsFunc>>('GetLatestCoreLogs').asFunction();
        _getCoreLogCount = _dylib.lookup<NativeFunction<GetCoreLogCountFunc>>('GetCoreLogCount').asFunction();
        _clearCoreLogs = _dylib.lookup<NativeFunction<ClearCoreLogsFunc>>('ClearCoreLogs').asFunction();
        _logger.log('VPN', 'Core logging functions loaded', LogLevel.info);
      } catch (e) {
        _logger.log('VPN', 'Core logging not available: $e', LogLevel.warning);
      }

      _initInfo();
      _isInitialized = true;
      _logger.log('VPN', 'VPN core initialized successfully', LogLevel.info);
    } catch (e) {
      _logger.log('VPN', 'Failed to load VPN library: $e', LogLevel.critical);
      debugPrint("Failed to load VPN library: $e");
      _isInitialized = false;
    }
  }

  void hostRoom(String code) async {
    if (!_isInitialized) return;
    _logger.log('VPN', 'Starting host mode with code: $code', LogLevel.info);
    final codePtr = code.toNativeUtf8();
    try {
      _startHost(codePtr);
      _logger.log('VPN', 'Host mode started successfully', LogLevel.info);

      if (Platform.isAndroid) {
          // On Android, we need to manually start VPN
          // Host IP is always 10.88.0.1
          await _startAndroidVpn("10.88.0.1");
      }
    } catch (e) {
      _logger.log('VPN', 'Failed to start host: $e', LogLevel.error);
    } finally {
      calloc.free(codePtr);
    }
  }

  void joinRoom(String code) {
    if (!_isInitialized) return;
    _logger.log('VPN', 'Joining room with code: $code', LogLevel.info);
    final codePtr = code.toNativeUtf8();
    try {
      _startJoin(codePtr);
      _logger.log('VPN', 'Join request sent successfully', LogLevel.info);

      if (Platform.isAndroid) {
          _waitForConnectionAndStartVpn();
      }
    } catch (e) {
      _logger.log('VPN', 'Failed to join room: $e', LogLevel.error);
    } finally {
      calloc.free(codePtr);
    }
  }

  Future<void> _startAndroidVpn(String ip) async {
      try {
          final int fd = await _channel.invokeMethod('startVPN', {'ip': ip});
          _logger.log('VPN', 'Got FD from Android: $fd', LogLevel.info);
          _startAndroidVPN(fd);
      } catch (e) {
          _logger.log('VPN', 'Failed to start Android VPN: $e', LogLevel.error);
      }
  }

  void _waitForConnectionAndStartVpn() {
      // 2 = Connected, 4 = Hosting, 6 = NeedsVPN
      Timer.periodic(const Duration(milliseconds: 500), (timer) {
          int state = getState();
          if (state == 2 || state == 6) { // Connected or NeedsVPN
              timer.cancel();
              String ip = getVirtualIP();
              if (ip.isNotEmpty) {
                  _startAndroidVpn(ip);
              } else {
                   _logger.log('VPN', 'State $state but no virtual IP?', LogLevel.warning);
              }
          } else if (state == 0) { // Disconnected
              timer.cancel();
          }
      });
  }

  String getVirtualIP() {
    if (!_isInitialized) return "";
    Pointer<Utf8> resultPtr = _getVirtualIP();
    if (resultPtr == nullptr) return "";
    String result = resultPtr.toDartString();
    if (result.isNotEmpty) {
       _freeCString(resultPtr);
    }
    return result;
  }

  String startManualMode() {
    if (!_isInitialized) return "ERROR";
    _logger.log('VPN', 'Starting manual mode', LogLevel.info);
    Pointer<Utf8> resultPtr = _startManualMode();
    if (resultPtr == nullptr) {
      _logger.log('VPN', 'Manual mode returned null', LogLevel.error);
      return "ERROR";
    }
    String result = resultPtr.toDartString();
    _logger.log('VPN', 'Manual mode endpoint: $result', LogLevel.info);
    _freeCString(resultPtr);
    return result;
  }

  void finalizeManual(String ip, int port) {
    if (!_isInitialized) return;
    _logger.log('VPN', 'Finalizing manual connection to $ip:$port', LogLevel.info);
    final ipPtr = ip.toNativeUtf8();
    try {
      _finalizeManual(ipPtr, port);
      _logger.log('VPN', 'Manual connection finalized', LogLevel.info);
    } catch (e) {
      _logger.log('VPN', 'Failed to finalize manual connection: $e', LogLevel.error);
    } finally {
      calloc.free(ipPtr);
    }
  }

  void stop() {
    if (!_isInitialized) return;
    _logger.log('VPN', 'Stopping VPN connection', LogLevel.info);
    try {
      _stopConnection();
      _logger.log('VPN', 'VPN connection stopped', LogLevel.info);
    } catch (e) {
      _logger.log('VPN', 'Error stopping connection: $e', LogLevel.error);
    }
  }

  // 0=Disc, 1=Connecting, 2=Connected, 4=Host, 5=ManualReady
  int getState() {
    if (!_isInitialized) return 0;
    return _getConnectionState();
  }

  // Returns [Rx, Tx] in bytes
  List<int> getTrafficStats() {
    if (!_isInitialized) return [0, 0];
    final rxPtr = calloc<Int64>();
    final txPtr = calloc<Int64>();
    try {
      _getTrafficStats(rxPtr, txPtr);
      final rx = rxPtr.value;
      final tx = txPtr.value;
      return [rx, tx];
    } finally {
      calloc.free(rxPtr);
      calloc.free(txPtr);
    }
  }

  // Returns latency in milliseconds, -1 if not connected
  int getLatency() {
    if (!_isInitialized) return -1;
    return _getLatency();
  }
  
  String getSelfEndpoint() {
    if (!_isInitialized) return "";
    Pointer<Utf8> resultPtr = _getSelfEndpoint();
    if (resultPtr == nullptr) return "";
    String result = resultPtr.toDartString();
    if (result.isNotEmpty) {
       _freeCString(resultPtr);
    }
    return result;
  }
  
  // Port Scanning Functions
  
  /// اسکن کامل تمام پورت‌های معروف
  /// Returns: تعداد پورت‌های باز
  int scanPeerPorts(String ip) {
    if (!_isInitialized) return 0;
    _logger.log('PortScan', 'Starting full port scan on $ip', LogLevel.info);
    final ipPtr = ip.toNativeUtf8();
    try {
      final result = _scanPeerPorts(ipPtr);
      _logger.log('PortScan', 'Full scan completed: $result ports found', LogLevel.info);
      return result;
    } catch (e) {
      _logger.log('PortScan', 'Port scan failed: $e', LogLevel.error);
      return 0;
    } finally {
      calloc.free(ipPtr);
    }
  }
  
  /// اسکن سریع پورت‌های پرکاربرد
  /// Returns: تعداد پورت‌های باز
  int quickScanPorts(String ip) {
    if (!_isInitialized) return 0;
    _logger.log('PortScan', 'Starting quick port scan on $ip', LogLevel.info);
    final ipPtr = ip.toNativeUtf8();
    try {
      final result = _quickScanPorts(ipPtr);
      _logger.log('PortScan', 'Quick scan completed: $result ports found', LogLevel.info);
      return result;
    } catch (e) {
      _logger.log('PortScan', 'Quick scan failed: $e', LogLevel.error);
      return 0;
    } finally {
      calloc.free(ipPtr);
    }
  }
  
  /// دریافت لیست پورت‌های باز (به صورت string با کاما جدا شده)
  /// مثال: "80,443,8080"
  String getOpenPorts(String ip) {
    if (!_isInitialized) return "";
    final ipPtr = ip.toNativeUtf8();
    try {
      Pointer<Utf8> resultPtr = _getOpenPorts(ipPtr);
      if (resultPtr == nullptr) return "";
      String result = resultPtr.toDartString();
      if (result.isNotEmpty) {
        _freeCString(resultPtr);
      }
      return result;
    } finally {
      calloc.free(ipPtr);
    }
  }
  
  // ============== CORE LOGGING ==============
  
  /// دریافت تمام لاگ‌های Go Core
  String getCoreLogs() {
    if (!_isInitialized || _getCoreLogs == null) return "";
    try {
      Pointer<Utf8> resultPtr = _getCoreLogs!();
      if (resultPtr == nullptr) return "";
      String result = resultPtr.toDartString();
      if (result.isNotEmpty) {
        _freeCString(resultPtr);
      }
      return result;
    } catch (e) {
      _logger.log('CoreLogs', 'Failed to get core logs: $e', LogLevel.error);
      return "";
    }
  }
  
  /// دریافت آخرین N لاگ
  String getLatestCoreLogs(int count) {
    if (!_isInitialized || _getLatestCoreLogs == null) return "";
    try {
      Pointer<Utf8> resultPtr = _getLatestCoreLogs!(count);
      if (resultPtr == nullptr) return "";
      String result = resultPtr.toDartString();
      if (result.isNotEmpty) {
        _freeCString(resultPtr);
      }
      return result;
    } catch (e) {
      _logger.log('CoreLogs', 'Failed to get latest core logs: $e', LogLevel.error);
      return "";
    }
  }
  
  /// تعداد لاگ‌های ذخیره شده
  int getCoreLogCount() {
    if (!_isInitialized || _getCoreLogCount == null) return 0;
    try {
      return _getCoreLogCount!();
    } catch (e) {
      return 0;
    }
  }
  
  /// پاک کردن لاگ‌های Core
  void clearCoreLogs() {
    if (!_isInitialized || _clearCoreLogs == null) return;
    try {
      _clearCoreLogs!();
      _logger.log('CoreLogs', 'Core logs cleared', LogLevel.info);
    } catch (e) {
      _logger.log('CoreLogs', 'Failed to clear core logs: $e', LogLevel.error);
    }
  }
  
  /// بررسی اینکه آیا لاگینگ Core فعال هست
  bool get isCoreLoggingAvailable => _getCoreLogs != null;
}
