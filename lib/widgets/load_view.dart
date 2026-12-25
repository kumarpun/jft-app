import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Loads data via [load], shows spinner/error/empty, pull-to-refresh.
/// Also reloads quietly when its tab is opened again or the app returns to the front, so newly published content appears.
class LoadView<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext, T) builder;
  final bool Function(T)? isEmpty;
  final String emptyText;
  final String? emptyTitle; // bold line above [emptyText]
  final IconData emptyIcon;
  const LoadView({
    super.key,
    required this.load,
    required this.builder,
    this.isEmpty,
    this.emptyText = 'Nothing here yet.',
    this.emptyTitle,
    this.emptyIcon = Icons.inbox_outlined,
  });
  @override
  State<LoadView<T>> createState() => _LoadViewState<T>();
}

class _LoadViewState<T> extends State<LoadView<T>> {
  late Future<T> _f = widget.load();
  late final AppLifecycleListener _life = AppLifecycleListener(onResume: () {
    if (_visible) _reloadQuietly();
  });
  bool _visible = true;
  bool _reloading = false;

  @override
  void initState() {
    super.initState();
    _life; // start listening
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  // IndexedStack marks the tabs it hides as not visible.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final was = _visible;
    _visible = Visibility.of(context);
    if (_visible && !was) _reloadQuietly();
  }

  // Keeps the current content on screen while loading and when the reload fails.
  Future<void> _reloadQuietly() async {
    if (_reloading) return;
    _reloading = true;
    final shown = _f;
    final T data;
    try {
      data = await widget.load();
    } catch (_) {
      return; // keep what is on screen; pull-to-refresh reports errors
    } finally {
      _reloading = false;
    }
    // A pull-to-refresh started meanwhile wins.
    if (!mounted || !identical(shown, _f)) return;
    setState(() {
      _f = SynchronousFuture(data);
    });
  }

  Future<void> _refresh() async {
    final f = widget.load();
    setState(() {
      _f = f;
    });
    try {
      await f;
    } catch (_) {}
  }

  bool _pageAtTop = true;

  // Also let nested vertical lists (e.g. an expanded set list) pull to refresh, but only while the page itself is at the top.
  bool _canRefresh(ScrollNotification n) {
    if (n.depth == 0) {
      _pageAtTop = n.metrics.extentBefore <= 0;
      return true;
    }
    return _pageAtTop && n.metrics.axis == Axis.vertical;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _f,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(children: [
              const SizedBox(height: 120),
              Icon(Icons.cloud_off, size: 48, color: context.pal.muted),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text('${snap.error}', textAlign: TextAlign.center, style: TextStyle(color: context.pal.muted)),
              ),
              const SizedBox(height: 16),
              Center(child: OutlinedButton(onPressed: _refresh, child: const Text('Retry'))),
            ]),
          );
        }
        final data = snap.data as T;
        if (widget.isEmpty?.call(data) ?? false) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 72, 16, 16), children: [
              EmptyState(icon: widget.emptyIcon, title: widget.emptyTitle, text: widget.emptyText),
            ]),
          );
        }
        return RefreshIndicator(onRefresh: _refresh, notificationPredicate: _canRefresh, child: widget.builder(context, data));
      },
    );
  }
}

/// Card shown when a list has nothing to show: gradient icon badge, optional title, muted text.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String? title;
  final String text;
  const EmptyState({super.key, required this.icon, this.title, required this.text});

  @override
  Widget build(BuildContext context) => LuxCard(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
        child: Column(children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppColors.brandGradient, boxShadow: AppColors.softShadow),
            child: Icon(icon, size: 34, color: Colors.white),
          ),
          const SizedBox(height: 18),
          if (title != null) ...[
            Text(title!, textAlign: TextAlign.center, style: TextStyle(color: context.pal.text, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
          ],
          Text(text, textAlign: TextAlign.center, style: TextStyle(color: context.pal.muted, fontSize: 14.5, height: 1.45, fontWeight: FontWeight.w500)),
        ]),
      );
}
