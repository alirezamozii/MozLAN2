import 'dart:io';
import 'dart:async';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

enum LogLevel { debug, info, warning, error, critical }

class LogEntry {
  final DateTime timestamp;
  final String source;
  final String message;
  final LogLevel level;

  LogEntry({
    required this.timestamp,
    required this.source,
    required this.message,
    required this.level,
  });

  String get formattedTime => DateFormat('HH:mm:ss.SSS').format(timestamp);
  String get levelString => level.name.toUpperCase();
}

class LoggerService {
  static final LoggerService _instance = LoggerService._internal();
  factory LoggerService() => _instance;
  LoggerService._internal();

  bool _isEnabled = false;
  final List<LogEntry> _logs = [];
  final StreamController<LogEntry> _logStreamController = StreamController<LogEntry>.broadcast();
  File? _logFile;
  
  Stream<LogEntry> get logStream => _logStreamController.stream;
  List<LogEntry> get logs => List.unmodifiable(_logs);
  bool get isEnabled => _isEnabled;

  Future<void> initialize() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final logsDir = Directory('${directory.path}/MozLAN/logs');
      
      if (!await logsDir.exists()) {
        await logsDir.create(recursive: true);
      }
      
      final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      _logFile = File('${logsDir.path}/mozlan_$timestamp.log');
      
      await _logFile!.writeAsString('=== MozLAN Log Started ===\n\n');
      
      log('Logger', 'Logger initialized', LogLevel.info);
    } catch (e) {
      print('Failed to initialize logger: $e');
    }
  }

  void enable() {
    _isEnabled = true;
    log('Logger', 'Developer logging enabled', LogLevel.info);
  }

  void disable() {
    log('Logger', 'Developer logging disabled', LogLevel.info);
    _isEnabled = false;
  }

  void log(String source, String message, LogLevel level) {
    if (!_isEnabled && level != LogLevel.critical) return;

    final entry = LogEntry(
      timestamp: DateTime.now(),
      source: source,
      message: message,
      level: level,
    );

    _logs.add(entry);
    _logStreamController.add(entry);
    _writeToFile(entry);
    print('[${entry.levelString}] [${entry.source}] ${entry.message}');
  }

  Future<void> _writeToFile(LogEntry entry) async {
    if (_logFile == null) return;
    
    try {
      final line = '[${entry.formattedTime}] [${entry.levelString}] [${entry.source}] ${entry.message}\n';
      await _logFile!.writeAsString(line, mode: FileMode.append);
    } catch (e) {
      print('Failed to write log: $e');
    }
  }

  void clear() {
    _logs.clear();
    log('Logger', 'Logs cleared', LogLevel.info);
  }

  Future<String> getLogsDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/MozLAN/logs';
  }
}
