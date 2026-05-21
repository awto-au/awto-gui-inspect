import 'package:flutter/material.dart';
import 'awto_ai_log_history.dart';
import 'awto_clipboard_export.dart';

class AwtoAiLogHistoryPanel extends StatefulWidget {
  final AwtoAiLogHistory history;

  const AwtoAiLogHistoryPanel({
    Key? key,
    required this.history,
  }) : super(key: key);

  @override
  State<AwtoAiLogHistoryPanel> createState() => _AwtoAiLogHistoryPanelState();
}

class _AwtoAiLogHistoryPanelState extends State<AwtoAiLogHistoryPanel> {
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('AI Log History (${widget.history.count})'),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      content: SizedBox(
        width: 600,
        height: 500,
        child: Column(
          children: [
            // Search/filter field
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by ID or type...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),

            // Event list
            Expanded(
              child: ListenableBuilder(
                listenable: widget.history,
                builder: (context, _) {
                  final filtered = widget.history.search(_searchController.text);
                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(
                        _searchController.text.isEmpty
                            ? 'No events logged'
                            : 'No matching events',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    );
                  }
                  return ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final record = filtered[index];
                      return _buildEventTile(context, record);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    await AwtoClipboardExport.copyCommandText(widget.history.exportJson());
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('History exported to clipboard')),
                      );
                    }
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('Export JSON'),
                ),
                TextButton.icon(
                  onPressed: () {
                    widget.history.clear();
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text('Clear'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventTile(BuildContext context, AwtoAiLogRecord record) {
    final statusIcon = _getStatusIcon(record.status);
    final statusColor = _getStatusColor(record.status);
    final timestamp = record.event.timestamp.toString().split('.')[0];
    final objectId = record.event.object?.id ?? '(no object)';
    final eventType = record.event.event;
    final comment = record.event.comment;

    return ListTile(
      leading: Icon(statusIcon, color: statusColor, size: 20),
      title: Row(
        children: [
          Text(timestamp, style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
          const SizedBox(width: 12),
          Expanded(
            child: Text(objectId, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(eventType, style: const TextStyle(fontSize: 12)),
          if (comment != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '💬 $comment',
                style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (record.status == AwtoAiLogStatus.failed && record.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                record.errorMessage!,
                style: const TextStyle(fontSize: 10, color: Colors.red),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
      onTap: () => _showEventDetails(context, record),
      trailing: const Icon(Icons.chevron_right, size: 20),
    );
  }

  IconData _getStatusIcon(AwtoAiLogStatus status) {
    switch (status) {
      case AwtoAiLogStatus.sent:
        return Icons.check_circle;
      case AwtoAiLogStatus.failed:
        return Icons.cancel;
      case AwtoAiLogStatus.pending:
        return Icons.schedule;
    }
  }

  Color _getStatusColor(AwtoAiLogStatus status) {
    switch (status) {
      case AwtoAiLogStatus.sent:
        return Colors.green;
      case AwtoAiLogStatus.failed:
        return Colors.red;
      case AwtoAiLogStatus.pending:
        return Colors.grey;
    }
  }

  void _showEventDetails(BuildContext context, AwtoAiLogRecord record) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Event ${record.id} Details'),
        content: SingleChildScrollView(
          child: SelectableText(
            record.event.toJsonString(),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              await AwtoClipboardExport.copyCommandText(record.event.toJsonString());
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Event JSON copied')),
                );
              }
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copy'),
          ),
        ],
      ),
    );
  }
}
