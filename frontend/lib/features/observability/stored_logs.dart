import 'package:flutter_fox_logging/flutter_fox_logging.dart';
import 'package:score/features/observability/storage/logs_store.dart';

class StoredLogSink({
  required Future<LogsStore> store,
  required LogsController logs,
}) with LogSinkMixin {
  this {
    _written = restored = store.then((store) async {
      _store = store;
      await store.keepLast(keptCount);
      final earlier = await store.readAll();
      logs.value = [...earlier.map(_fromJson), ...logs.value];
    });
  }

  late final Future<void> restored;

  static const keptCount = LogsController.maxLogCount;

  @override
  LogFilter get filter => const LogFilter.none();

  late LogsStore _store;

  late Future<void> _written;

  var _writtenSinceTrimmed = 0;

  @override
  Future<void> write(LogRecord logRecord) {
    final json = _toJson(logRecord);
    return _written = _written
        .then((_) async {
          await _store.write(json);
          if (++_writtenSinceTrimmed >= keptCount) {
            _writtenSinceTrimmed = 0;
            await _store.keepLast(keptCount);
          }
        })
        .catchError((Object _) {});
  }

  static Map<String, Object?> _toJson(LogRecord record) => {
    'time': record.time.toIso8601String(),
    'level': record.level.name,
    'levelValue': record.level.value,
    'logger': record.loggerName,
    'message': record.message,
    'error': ?record.error?.toString(),
    'stackTrace': ?record.stackTrace?.toString(),
  };

  static LogRecord _fromJson(Map<String, Object?> json) {
    final name = json['level']! as String;
    final value = json['levelValue']! as int;
    final stackTrace = json['stackTrace'] as String?;
    return _StoredLogRecord(
      loggedAt: DateTime.parse(json['time']! as String),
      level: Level.LEVELS.firstWhere(
        (level) => level.value == value,
        orElse: () => Level(name, value),
      ),
      message: json['message']! as String,
      loggerName: json['logger']! as String,
      error: json['error'],
      stackTrace: stackTrace == null ? null : StackTrace.fromString(stackTrace),
    );
  }
}

class _StoredLogRecord({
  required final DateTime loggedAt,
  required Level level,
  required String message,
  required String loggerName,
  Object? error,
  StackTrace? stackTrace,
}) extends LogRecord {
  this : super(level, message, loggerName, error, stackTrace);

  @override
  DateTime get time => loggedAt;
}
