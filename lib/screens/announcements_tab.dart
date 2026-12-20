import 'package:flutter/material.dart';
import '../models.dart';
import '../state/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/load_view.dart';
import '../widgets/net_image.dart';
import '../widgets/ui.dart';

class AnnouncementsTab extends StatelessWidget {
  final AuthController auth;
  const AnnouncementsTab({super.key, required this.auth});

  @override
  Widget build(BuildContext context) {
    return LoadView<List<Announcement>>(
      load: () async => (await auth.repo.announcements()).where((a) => !a.featured).toList(),
      isEmpty: (l) => l.isEmpty,
      emptyTitle: 'No news yet',
      emptyText: 'Announcements from JFT Sensei will appear here.',
      emptyIcon: Icons.campaign_outlined,
      builder: (c, list) => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (c, i) {
          final a = list[i];
          return FadeSlide(index: i, child: LuxCard(
            padding: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                NetImage(api: auth.api, url: a.imageUrl),
                Row(children: [
                  Expanded(child: Text(a.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                  if (a.secondsLeft >= 60) LiveLeft(seconds: a.secondsLeft, builder: (l) => Pill(l, icon: Icons.timer_outlined)),
                ]),
                if (a.body.isNotEmpty) ...[const SizedBox(height: 8), Text(a.body)],
              ]),
            ),
          ));
        },
      ),
    );
  }
}
