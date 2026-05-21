import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'awto_ai_log_sink.dart';

enum AwtoAiLogStatus {
  pending,
  sent,
  failed,
}

class AwtoAiLogRecord {
  final String id;
  final AwtoInspectEvent event;
  AwtoAiLogStatus status;
  String? errorMessage;

  AwtoAiLogRecord({
    required this.id,
    required this.event,
    this.status = AwtoAiLogStatus.pending,
    this.errorMessage,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event': event.toJson(),
      'status': status.name,
      if (errorMessage != null) 'error': errorMessage,
    };
  }
}

class AwtoAiLogHistory extends ChangeNotifier implements AwtoAiLogSink {
  final AwtoAiLogSink? inner;
  final List<AwtoAiLogRecord> _records = [];
  int _nextId = 0;

  AwtoAiLogHistory({this.inner});

  List<AwtoAiLogRecord> get records => List.unmodifiable(_records);

  int get count => _records.length;

  List<AwtoAiLogRecord> filtered({String? objectId, String? eventType}) {
    return _records.where((record) {
      if (objectId != null && record.event.object?.id != objectId) return false;
      if (eventType != null && record.event.event != eventType) return false;
      return true;
    }).toList();
  }

  List<AwtoAiLogRecord> search(String query) {
    if (query.isEmpty) return records;
    final lower = query.toLowerCase();
    return _records.where((record) {
      final objId = record.event.object?.id ?? '';
      final eventType = record.event.event;
      final comment = record.event.comment ?? '';
      return objId.toLowerCase().contains(lower) ||
          eventType.toLowerCase().contains(lower) ||
          comment.toLowerCase().contains(lower);
    }).toList();
  }

  void clear() {
    _records.clear();
    notifyListeners();
  }

  String exportJson() {
    return jsonEncode({
      'version': '1.0',
      'generated_at': DateTime.now().toIso8601String(),
      'records': _records.map((r) => r.toJson()).toList(),
    });
  }

  @override
  Future<void> logInspectEvent(AwtoInspectEvent event) async {
    final record = AwtoAiLogRecord(
      id: '${_nextId++}',
      event: event,
      status: AwtoAiLogStatus.pending,
    );
    _records.add(record);
    notifyListeners();

    try {
      await inner?.logInspectEvent(event);
      record.status = AwtoAiLogStatus.sent;
    } catch (e) {
      record.status = AwtoAiLogStatus.failed;
      record.errorMessage = e.toString();
    }
    notifyListeners();
  }
}
