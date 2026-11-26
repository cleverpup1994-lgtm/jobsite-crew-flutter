import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../models/worker.dart';
import '../widgets/common.dart';
import 'login_screen.dart';
import 'worker_detail_screen.dart';

/// Home screen: a searchable, paginated list of crew members.
class CrewListScreen extends StatefulWidget {
  const CrewListScreen({super.key, required this.api, required this.userName});

  final ApiClient api;
  final String userName;

  @override
  State<CrewListScreen> createState() => _CrewListScreenState();
}

class _CrewListScreenState extends State<CrewListScreen> {
  static const _pageSize = 20;

  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  final List<Worker> _workers = [];
  int _total = 0;
  bool _loading = false;
  String? _error;

  /// Bumped on every new search so late responses from an old search
  /// can't overwrite newer results.
  int _requestId = 0;

  bool get _hasMore => _workers.length < _total;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  /// Loads the next page once the user is near the bottom.
  void _onScroll() {
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300 &&
        !_loading &&
        _hasMore &&
        _error == null) {
      _loadMore();
    }
  }

  /// Waits for the user to stop typing before searching.
  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _reload);
  }

  Future<void> _reload() async {
    _requestId++;
    setState(() {
      _workers.clear();
      _total = 0;
      _error = null;
    });
    await _loadMore(firstPage: true);
  }

  Future<void> _loadMore({bool firstPage = false}) async {
    final id = _requestId;
    setState(() => _loading = true);
    try {
      final page = await widget.api.fetchCrew(
        skip: firstPage ? 0 : _workers.length,
        limit: _pageSize,
        query: _search.text,
      );
      if (!mounted || id != _requestId) return;
      setState(() {
        _workers.addAll(page.workers);
        _total = page.total;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  void _logout() {
    widget.api.logout();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => LoginScreen(api: widget.api)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Crew on site'),
            Text(
              'Signed in as ${widget.userName}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search crew by name',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          _reload();
                        },
                      ),
              ),
            ),
          ),
          if (_total > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '$_total crew members',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildList() {
    // First load: full-screen spinner, error or empty state.
    if (_workers.isEmpty) {
      if (_loading) return const Center(child: CircularProgressIndicator());
      if (_error != null) {
        return MessageView(
          icon: Icons.cloud_off,
          message: _error!,
          onRetry: _reload,
        );
      }
      return MessageView(
        icon: Icons.person_search,
        message: _search.text.isEmpty
            ? 'No crew members yet.'
            : 'No one matches "${_search.text}".',
      );
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.separated(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        // One extra row at the end for the "loading more" spinner or error.
        itemCount: _workers.length + (_hasMore || _error != null ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          if (i == _workers.length) return _buildFooter();
          return _WorkerTile(
            worker: _workers[i],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => WorkerDetailScreen(
                  api: widget.api,
                  worker: _workers[i],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFooter() {
    if (_error != null) {
      return TextButton.icon(
        onPressed: () {
          setState(() => _error = null);
          _loadMore();
        },
        icon: const Icon(Icons.refresh),
        label: Text('$_error Tap to retry.'),
      );
    }
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _WorkerTile extends StatelessWidget {
  const _WorkerTile({required this.worker, required this.onTap});

  final Worker worker;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Hero(
          tag: 'avatar-${worker.id}',
          child: WorkerAvatar(worker: worker),
        ),
        title: Text(worker.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${worker.role} · ${worker.department}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
