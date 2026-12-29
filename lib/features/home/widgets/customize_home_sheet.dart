import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sliding_segmented_control.dart';

class CustomizeHomeSheet extends ConsumerWidget {
  const CustomizeHomeSheet({super.key});

  String _label(String id, bool isBn) {
    return switch (id) {
      'hydration' => isBn ? 'পানি পান কার্ড' : 'Hydration Ring',
      'steps' => isBn ? 'হাঁটা কার্ড' : 'Steps Ring',
      'sleep' => isBn ? 'ঘুম কার্ড' : 'Sleep Ring',
      'medicines' => isBn ? 'ওষুধ কার্ড' : 'Medicines Ring',
      'bp_sugar' => isBn ? 'রক্তচাপ ও সুগার কার্ড' : 'BP & Sugar Quick Card',
      'next_medicine' => isBn ? 'পরবর্তী ওষুধ' : 'Next Medicine',
      'insights' => isBn ? 'স্বাস্থ্য বিশ্লেষণ' : 'Smart Daily Insights',
      'quick_modules' => isBn ? 'দ্রুত মডিউল' : 'Quick Modules',
      _ => id,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider);
    final isBn = settings.isBengali;
    final order = List<String>.from(settings.dashboardOrder);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isBn ? 'হোম কাস্টমাইজ করুন' : 'Customize Home',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(appSettingsProvider.notifier).resetDashboardLayout(),
                child: Text(isBn ? 'রিসেট' : 'Reset'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SlidingSegmentedControl(
            labels: [
              isBn ? '২×২ গ্রিড' : '2×2 Grid',
              isBn ? 'কম্প্যাক্ট লিস্ট' : 'Compact List',
            ],
            selectedIndex: settings.dashboardLayout == 'grid' ? 0 : 1,
            onChanged: (idx) => ref
                .read(appSettingsProvider.notifier)
                .setDashboardLayout(idx == 0 ? 'grid' : 'list'),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 310,
            child: ReorderableListView.builder(
              itemCount: order.length,
              onReorder: (oldIdx, newIdx) {
                if (newIdx > oldIdx) newIdx -= 1;
                final item = order.removeAt(oldIdx);
                order.insert(newIdx, item);
                ref.read(appSettingsProvider.notifier).setDashboardOrder(order);
              },
              itemBuilder: (context, index) {
                final id = order[index];
                final visible = !settings.hiddenCards.contains(id);
                return SwitchListTile(
                  key: ValueKey(id),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  secondary: const Icon(Icons.drag_handle_rounded),
                  title: Text(
                    _label(id, isBn),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  value: visible,
                  onChanged: (_) => ref
                      .read(appSettingsProvider.notifier)
                      .toggleCardVisibility(id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
