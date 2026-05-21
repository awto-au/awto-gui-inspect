import 'awto_command_metadata.dart';

class AwtoCommandRecord {
  final String widgetId;
  final AwtoCommandMetadata command;
  final DateTime timestamp;
  final String? result;

  AwtoCommandRecord({
    required this.widgetId,
    required this.command,
    required this.timestamp,
    this.result,
  });

  Map<String, dynamic> toJson() {
    return {
      'widget_id': widgetId,
      'command': command.toJson(),
      'timestamp': timestamp.toIso8601String(),
      if (result != null) 'result': result,
    };
  }

  @override
  String toString() => '$widgetId: ${command.command} at ${timestamp.toIso8601String()}';
}
