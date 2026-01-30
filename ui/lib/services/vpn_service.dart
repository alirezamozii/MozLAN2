import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

// Typedefs
typedef InitInfoFunc = Void Function();
typedef InitInfo = void Function();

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

class VpnService {
  static final VpnService _instance = VpnService._internal();
  factory VpnService() => _instance;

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

  bool _isInitialized = false;

  VpnService._internal() {
    _loadLibrary();
  }

  void _loadLibrary() {
    if (Platform.isWindows) {
      try {
        _dylib = DynamicLibrary.open('mozlan_core.dll');
        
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
        
        _initInfo();
        _isInitialized = true;
      } catch (e) {
        // Failed to load VPN library
        debugPrint("Failed to load VPN library: $e");
      }
    }
  }

  void hostRoom(String code) {
    if (!_isInitialized) return;
    final codePtr = code.toNativeUtf8();
    try {
      _startHost(codePtr);
    } finally {
      calloc.free(codePtr);
    }
  }

  void joinRoom(String code) {
    if (!_isInitialized) return;
    final codePtr = code.toNativeUtf8();
    try {
      _startJoin(codePtr);
    } finally {
      calloc.free(codePtr);
    }
  }

  String startManualMode() {
    if (!_isInitialized) return "ERROR";
    Pointer<Utf8> resultPtr = _startManualMode();
    if (resultPtr == nullptr) return "ERROR";
    String result = resultPtr.toDartString();
    // Free the C string allocated by Go
    _freeCString(resultPtr);
    return result;
  }

  void finalizeManual(String ip, int port) {
    if (!_isInitialized) return;
    final ipPtr = ip.toNativeUtf8();
    try {
      _finalizeManual(ipPtr, port);
    } finally {
      calloc.free(ipPtr);
    }
  }

  void stop() {
    if (!_isInitialized) return;
    _stopConnection();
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
    final ipPtr = ip.toNativeUtf8();
    try {
      return _scanPeerPorts(ipPtr);
    } finally {
      calloc.free(ipPtr);
    }
  }
  
  /// اسکن سریع پورت‌های پرکاربرد
  /// Returns: تعداد پورت‌های باز
  int quickScanPorts(String ip) {
    if (!_isInitialized) return 0;
    final ipPtr = ip.toNativeUtf8();
    try {
      return _quickScanPorts(ipPtr);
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
}
