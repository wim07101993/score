import 'package:behaviour/behaviour.dart';
import 'package:logging/logging.dart';
import 'package:score/storage/api_exception.dart';

class const LoggingBehaviourMonitor({
  required final Logger Function(String name) logger,
}) implements BehaviourMonitor {
  @override
  BehaviourTrack createBehaviourTrack(BehaviourMixin behaviour) =>
      _LoggingTrack(behaviour: behaviour, log: logger(behaviour.tag));
}

class _LoggingTrack({
  required BehaviourMixin behaviour,
  required final Logger log,
}) extends BehaviourTrack {
  this : super(behaviour);

  final Map<String, Object> _attributes = {};

  String get _withAttributes =>
      _attributes.isEmpty ? '' : ' ${_attributes.entries.join(', ')}';

  @override
  void start() => log.finer('${behaviour.description}$_withAttributes');

  @override
  void end() => log.finer('done ${behaviour.description}');

  // A request that did not reach the server says so for a person; what the
  // logs want is why it did not.
  @override
  void stopWithException(Exception exception, StackTrace stackTrace) =>
      log.warning(
        'failed ${behaviour.description}$_withAttributes',
        switch (exception) {
          ApiException(:final cause?) => cause,
          _ => exception,
        },
        stackTrace,
      );

  @override
  void stopWithError(Object error, StackTrace stackTrace) => log.severe(
    'failed ${behaviour.description}$_withAttributes',
    error,
    stackTrace,
  );

  @override
  void addAttribute(String key, Object value) => _attributes[key] = value;
}
