import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'shop_photo.dart';
import 'storefront.dart';

import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'log_visit.dart';
import 'theme.dart';
import 'visit_controller.dart';
import 'visits.dart';

class Today extends GetView<VisitController> {
  const Today({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.sync,
                child: Obx(() {
                  final items = controller.visits.toList();
                  final error = controller.readError.value;
                  return CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      const _Header(),
                      if (items.isEmpty && !error)
                        const SliverFillRemaining(hasScrollBody: false, child: _Empty())
                      else
                        SliverList.builder(
                          itemCount: items.length,
                          itemBuilder: (context, i) => _Entry(
                            key: ValueKey(items[i].id),
                            visit: items[i],
                            last: i == items.length - 1,
                          ),
                        ),
                    ],
                  );
                }),
              ),
            ),
            Footer(
              FilledButton.icon(
                icon: const Icon(LucideIcons.plus),
                label: const Text('Log visit'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const LogVisit()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends GetView<VisitController> {
  const _Header();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Obx(() {
      final items = controller.visits;
      final offline = controller.offline.value;
      final failed = controller.failed.value;
      final error = controller.readError.value;
      final waiting = controller.pendingCount.value;
      final busy = controller.sending.value.isNotEmpty;
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(gutter, 16, gutter, 0),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.route, color: c.primary, size: 26),
                        const SizedBox(width: 8),
                        Text('Fieldlog', style: theme.textTheme.titleLarge),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: busy ? null : controller.sync,
                      icon: Icon(
                        offline
                            ? LucideIcons.cloudOff
                            : waiting > 0
                            ? LucideIcons.refreshCw
                            : LucideIcons.cloudCheck,
                        size: 19,
                      ),
                      label: Text(
                        error
                            ? 'Read error'
                            : offline
                            ? 'Offline'
                            : busy
                            ? 'Syncing'
                            : waiting > 0
                            ? '$waiting pending'
                            : items.isEmpty
                            ? 'Online'
                            : 'All synced',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Today’s visits', style: theme.textTheme.headlineLarge),
              const SizedBox(height: 8),
              Text(
                [
                  DateFormat('EEEE, MMMM d').format(controller.day.value),
                  if (items.isNotEmpty) '${items.length} ${items.length == 1 ? 'visit' : 'visits'}',
                ].join('  ·  '),
              ),
              const SizedBox(height: 24),
              if (error || offline || failed)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: c.primaryContainer, borderRadius: corners),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        error
                            ? 'Could not read the visit log.'
                            : offline
                            ? 'Visits stay on this phone and sync when you reconnect.'
                            : 'Saved on this phone. Sync failed and will retry automatically.',
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (error || failed)
                        TextButton(onPressed: controller.sync, child: const Text('Retry now')),
                    ],
                  ),
                ),
              if (items.isNotEmpty) const SizedBox(height: 8),
            ],
          ),
        ),
      );
    });
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 72),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: AspectRatio(
              aspectRatio: 280 / 160,
              child: CustomPaint(painter: Storefront(t.colorScheme)),
            ),
          ),
          const SizedBox(height: 24),
          Text('No visits yet', style: t.textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Log your first shop visit, even without a signal.', textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _Entry extends GetView<VisitController> {
  const _Entry({required this.visit, required this.last, super.key});
  final Visit visit;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: gutter),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                const SizedBox(height: 22),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: visit.synced ? c.primary : c.surface,
                    border: Border.all(color: c.primary, width: 2),
                  ),
                ),
                if (!last) Expanded(child: Container(width: 1, color: c.outlineVariant)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: last ? null : Border(bottom: BorderSide(color: c.outlineVariant)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(visit.shop, style: t.textTheme.titleLarge)),
                        const SizedBox(width: 8),
                        Text(DateFormat.jm().format(visit.time)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      visit.outcome.label,
                      style: t.textTheme.bodyLarge?.copyWith(
                        color: c.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (visit.note.isNotEmpty)
                      Padding(padding: const EdgeInsets.only(top: 4), child: Text(visit.note)),
                    const SizedBox(height: 12),
                    if (visit.hasPhoto) ...[
                      SavedPhoto(visit.id, key: ValueKey(visit.id)),
                      const SizedBox(height: 12),
                    ],
                    Obx(() {
                      final sending = controller.sending.value == visit.id;
                      final color = visit.synced ? c.primary : c.onSurfaceVariant;
                      return Row(
                        children: [
                          Icon(
                            visit.synced
                                ? LucideIcons.cloudCheck
                                : sending
                                ? LucideIcons.refreshCw
                                : LucideIcons.clock3,
                            size: 17,
                            color: color,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              visit.synced
                                  ? 'Synced'
                                  : sending
                                  ? 'Syncing'
                                  : 'Pending sync',
                              style: t.textTheme.bodyMedium?.copyWith(color: color),
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
