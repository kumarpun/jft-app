import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Loads data via [load], shows spinner/error/empty, pull-to-refresh.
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

  Future<void> _refresh() async {
    final f = widget.load();
    setState(() {
      _f = f;
    });
    try {
      await f;
    } catch (_) {}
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
        return RefreshIndicator(onRefresh: _refresh, child: widget.builder(context, data));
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
