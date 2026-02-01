import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/packs/pack_registry.dart';
import '../../data/repositories/pack_repository.dart';
import 'backlog_screen.dart';
import 'pack_detail_screen.dart';

class PackListScreen extends StatelessWidget {
  const PackListScreen({super.key});

  List<Widget> _badgeChips(List<PackBadgeType> badges) {
    String label(PackBadgeType b) => switch (b) {
          PackBadgeType.recommended => 'แนะนำ',
          PackBadgeType.popular => 'ยอดนิยม',
          PackBadgeType.pro => 'Pro',
        };

    IconData icon(PackBadgeType b) => switch (b) {
          PackBadgeType.recommended => Icons.verified,
          PackBadgeType.popular => Icons.star,
          PackBadgeType.pro => Icons.lock,
        };

    return badges
        .map((b) => Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Chip(
                visualDensity: VisualDensity.compact,
                label: Text(label(b)),
                avatar: Icon(icon(b), size: 18),
              ),
            ))
        .toList();
  }

  String _prettyCategory(String c) {
    return switch (c) {
      'fluids' => 'เธเธญเธเน€เธซเธฅเธง',
      'filters' => 'เธเธฃเธญเธ',
      'diesel' => 'เธ”เธตเน€เธเธฅ/DPF/EGR',
      'tires' => 'เธขเธฒเธ/เธฅเนเธญ',
      'safety' => 'เธเธงเธฒเธกเธเธฅเธญเธ”เธ เธฑเธข/เธเนเธงเธเธฅเนเธฒเธ',
      'electrical' => 'เนเธเธเนเธฒ',
      _ => c,
    };
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<PackRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Service Packs'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'backlog') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BacklogScreen()),
                );
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'backlog',
                child: Text('Backlog'),
              ),
            ],
          ),
        ],
      ),
      body: ListView.separated(
        itemCount: PackRegistry.packs.length,
        separatorBuilder: (_, __) => const Divider(height: 0),
        itemBuilder: (_, i) {
          final pack = PackRegistry.packs[i];

          return FutureBuilder<Map<String, int>>(
            future: repo.getCategoryCounts(pack.key),
            builder: (context, snapshot) {
              final counts = snapshot.data ?? {};
              final total = counts.values.fold<int>(0, (a, b) => a + b);

              final summary = counts.isEmpty
                  ? 'เธเธณเธฅเธฑเธเนเธซเธฅเธ”...'
                  : counts.entries
                      .map((e) => '${_prettyCategory(e.key)} ${e.value}')
                      .join(' โ€ข ');

              return ListTile(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pack.name),
                    if (pack.badges.isNotEmpty) const SizedBox(height: 6),
                    if (pack.badges.isNotEmpty)
                      Wrap(
                        children: _badgeChips(pack.badges),
                      ),
                  ],
                ),
                subtitle: Text('$total เธฃเธฒเธขเธเธฒเธฃ โ€ข $summary'),
                trailing: Icon(pack.isPro ? Icons.lock : Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PackDetailScreen(pack: pack),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}



