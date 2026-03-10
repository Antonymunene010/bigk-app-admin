import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' show AnchorElement, Blob, Url;

import '../../services/admin_api.dart';
import '../../services/localization_service.dart';

class AlertsAuditScreen extends StatefulWidget {
  const AlertsAuditScreen({super.key});

  @override
  State<AlertsAuditScreen> createState() => _AlertsAuditScreenState();
}

class _AlertsAuditScreenState extends State<AlertsAuditScreen> {
  late Future<List<AlertEvent>> _alertsFuture;
  late Future<List<AuditLogEntry>> _auditFuture;

  @override
  void initState() {
    super.initState();
    _alertsFuture = AdminApi.instance.fetchAlertEvents();
    _auditFuture = AdminApi.instance.fetchAuditLogs();
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'critical':
        return Colors.redAccent;
      case 'warning':
        return Colors.orangeAccent;
      default:
        return Colors.blueAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Expanded(
            child: FutureBuilder<List<AlertEvent>>(
              future: _alertsFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _AlertList(alerts: snapshot.data!, severityColor: _severityColor);
              },
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: FutureBuilder<List<AuditLogEntry>>(
              future: _auditFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _AuditList(entries: snapshot.data!);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertList extends StatelessWidget {
  const _AlertList({required this.alerts, required this.severityColor});

  final List<AlertEvent> alerts;
  final Color Function(String) severityColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('active_alerts'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: alerts.length,
              separatorBuilder: (context, index) => const Divider(height: 1, color: Colors.white12),
              itemBuilder: (context, index) {
                final alert = alerts[index];
                final color = severityColor(alert.severity);
                return ListTile(
                  title: Text(alert.title, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                  subtitle: Text(alert.message, style: const TextStyle(color: Colors.white70)),
                  trailing: Text('${alert.timestamp.hour}:${alert.timestamp.minute.toString().padLeft(2, '0')}h'),
                  onTap: () {},
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditList extends StatelessWidget {
  const _AuditList({required this.entries});

  final List<AuditLogEntry> entries;

  void _exportAuditLogs(BuildContext context) {
    if (entries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('no_audit_logs'))),
      );
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln('Timestamp,Actor,Action,Target,Status');
    for (final entry in entries) {
      final escapedAction = entry.action.replaceAll(',', ' ');
      final escapedTarget = entry.target.replaceAll(',', ' ');
      buffer.writeln('${entry.timestamp.toIso8601String()},${entry.actor},$escapedAction,$escapedTarget,${entry.status}');
    }

    final blob = Blob([buffer.toString()], 'text/csv');
    final url = Url.createObjectUrlFromBlob(blob);
    AnchorElement(href: url)
      ..setAttribute('download', 'audit_logs_${DateTime.now().millisecondsSinceEpoch}.csv')
      ..click();
    Url.revokeObjectUrl(url);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr('exported_audit_logs').replaceAll('{count}', entries.length.toString())), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(context.tr('audit_trail'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () => _exportAuditLogs(context),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: Text(context.tr('export')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return Card(
                  color: Colors.white.withValues(alpha: 0.02),
                  child: ListTile(
                    title: Text(entry.action),
                    subtitle: Text('${entry.actor} · ${entry.target}'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          entry.status,
                          style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.w600),
                        ),
                        Text('${entry.timestamp.hour}:${entry.timestamp.minute.toString().padLeft(2, '0')}h',
                            style: const TextStyle(fontSize: 12, color: Colors.white54)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
