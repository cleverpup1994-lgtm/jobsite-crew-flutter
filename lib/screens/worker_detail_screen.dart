import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../models/worker.dart';
import '../widgets/common.dart';

/// Details page. Shows the list record right away, then refreshes it with
/// the full record from the API so the screen never starts blank.
class WorkerDetailScreen extends StatefulWidget {
  const WorkerDetailScreen({super.key, required this.api, required this.worker});

  final ApiClient api;
  final Worker worker;

  @override
  State<WorkerDetailScreen> createState() => _WorkerDetailScreenState();
}

class _WorkerDetailScreenState extends State<WorkerDetailScreen> {
  late Worker _worker = widget.worker;
  bool _refreshing = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _refreshing = true;
      _error = null;
    });
    try {
      final fresh = await widget.api.fetchWorker(widget.worker.id);
      if (mounted) setState(() => _worker = fresh);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _copy(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final w = _worker;

    return Scaffold(
      appBar: AppBar(
        title: Text(w.fullName),
        bottom: _refreshing
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Hero(
                tag: 'avatar-${w.id}',
                child: WorkerAvatar(worker: w, radius: 56),
              ),
            ),
            const SizedBox(height: 16),
            Text(w.fullName, textAlign: TextAlign.center, style: text.headlineSmall),
            const SizedBox(height: 4),
            Text(
              w.role,
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(color: scheme.primary),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                "Couldn't refresh: $_error Showing saved info.",
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error),
              ),
            ],
            const SizedBox(height: 24),
            _Section(title: 'Work', rows: [
              _InfoRow(icon: Icons.badge_outlined, label: 'Department', value: w.department),
              if (w.company.isNotEmpty)
                _InfoRow(icon: Icons.apartment, label: 'Company', value: w.company),
              if (w.siteAddress.isNotEmpty)
                _InfoRow(icon: Icons.location_on_outlined, label: 'Site', value: w.siteAddress),
            ]),
            const SizedBox(height: 16),
            _Section(title: 'Contact', rows: [
              if (w.phone.isNotEmpty)
                _InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  value: w.phone,
                  onTap: () => _copy('Phone', w.phone),
                ),
              if (w.email.isNotEmpty)
                _InfoRow(
                  icon: Icons.mail_outline,
                  label: 'Email',
                  value: w.email,
                  onTap: () => _copy('Email', w.email),
                ),
              if (w.age > 0)
                _InfoRow(icon: Icons.cake_outlined, label: 'Age', value: '${w.age}'),
            ]),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(title, style: Theme.of(context).textTheme.labelLarge),
            ),
            ...rows,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(value),
      subtitle: Text(label),
      trailing: onTap == null ? null : const Icon(Icons.copy, size: 18),
      onTap: onTap,
    );
  }
}
