import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/scout_ui.dart';
import '../../core/utils/formatters.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

/// Applications tab — the tracker (03_App_Flow.md §6).
class ApplicationsScreen extends ConsumerStatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  ConsumerState<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends ConsumerState<ApplicationsScreen> {
  ApplicationStatus? _filter = ApplicationStatus.planToApply;

  static const List<ApplicationStatus> _tabs = [
    ApplicationStatus.planToApply,
    ApplicationStatus.applied,
    ApplicationStatus.interview,
    ApplicationStatus.offer,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = ScoutColors.of(context);
    final text = Theme.of(context).textTheme;
    final cards = ref.watch(applicationCardsProvider);
    final store = ref.read(storeProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Applications', style: text.headlineMedium),
                    Text(
                      'Track where you have applied',
                      style: text.bodyMedium?.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: cards.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) =>
                    ScoutEmptyState(message: 'Something went wrong: $error'),
                data: (items) {
                  final followUps = items
                      .where((card) =>
                          card.application.followUpAt != null &&
                          card.application.status != ApplicationStatus.closed &&
                          card.application.status != ApplicationStatus.rejected)
                      .toList()
                    ..sort((a, b) => a.application.followUpAt!
                        .compareTo(b.application.followUpAt!));
                  final filtered = _filter == null
                      ? items
                      : items
                          .where((card) => card.application.status == _filter)
                          .toList();

                  final counts = <ApplicationStatus, int>{
                    for (final status in ApplicationStatus.values)
                      status: items
                          .where((card) => card.application.status == status)
                          .length,
                  };

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      ScoutSpace.lg,
                      ScoutSpace.xs,
                      ScoutSpace.lg,
                      ScoutSpace.xl,
                    ),
                    children: [
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            ScoutFilterPill(
                              label: 'All ${items.length}',
                              compact: true,
                              selected: _filter == null,
                              onTap: () => setState(() => _filter = null),
                            ),
                            const SizedBox(width: ScoutSpace.xs + 2),
                            ScoutFilterPill(
                              label: 'Planned '
                                  '${counts[ApplicationStatus.planToApply] ?? 0}',
                              compact: true,
                              selected:
                                  _filter == ApplicationStatus.planToApply,
                              onTap: () => setState(
                                () => _filter = ApplicationStatus.planToApply,
                              ),
                            ),
                            for (final status in _tabs) ...[
                              if (status != ApplicationStatus.planToApply) ...[
                                const SizedBox(width: ScoutSpace.xs + 2),
                                ScoutFilterPill(
                                  label: '${status.label} '
                                      '${counts[status] ?? 0}',
                                  compact: true,
                                  selected: _filter == status,
                                  onTap: () => setState(() => _filter = status),
                                ),
                              ],
                            ],
                            for (final status in const [
                              ApplicationStatus.rejected,
                              ApplicationStatus.closed,
                            ]) ...[
                              const SizedBox(width: ScoutSpace.xs + 2),
                              if ((counts[status] ?? 0) > 0)
                                ScoutFilterPill(
                                  label: '${status.label} ${counts[status]}',
                                  compact: true,
                                  selected: _filter == status,
                                  onTap: () => setState(() => _filter = status),
                                ),
                            ],
                          ],
                        ),
                      ),
                      if (followUps.isNotEmpty) ...[
                        const SizedBox(height: ScoutSpace.sm),
                        _FollowUpPanel(
                          cards: followUps,
                          onReschedule: (card) async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate:
                                  card.application.followUpAt ?? DateTime.now(),
                              firstDate: DateTime.now()
                                  .subtract(const Duration(days: 30)),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 120)),
                            );
                            if (picked == null) return;
                            await store.updateApplication(
                              card.application.copyWith(followUpAt: picked),
                            );
                          },
                          onMarkSent: (card) async {
                            final next =
                                DateTime.now().add(const Duration(days: 7));
                            await store.updateApplication(
                              card.application.copyWith(followUpAt: next),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Follow-up logged — next check-in in 7 days.',
                                ),
                              ),
                            );
                          },
                          onOpen: (card) => context
                              .push('/application/${card.application.id}'),
                        ),
                      ],
                      const SizedBox(height: ScoutSpace.sm),
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: ScoutSpace.md),
                          child: Text(
                            items.isEmpty
                                ? 'Your plans and progress will show up here.\n'
                                    'Save a job or add an application to get started.'
                                : 'No ${_filter?.label.toLowerCase() ?? 'applications'} yet.',
                            textAlign: TextAlign.center,
                            style:
                                text.bodyMedium?.copyWith(color: colors.muted),
                          ),
                        )
                      else
                        for (final card in filtered) ...[
                          _ApplicationCard(
                            key: ValueKey('app-${card.application.id}'),
                            card: card,
                            onOpen: () => context
                                .push('/application/${card.application.id}'),
                            onMarkApplied: () => _markApplied(card),
                          ),
                          const SizedBox(height: ScoutSpace.sm),
                        ],
                      const SizedBox(height: ScoutSpace.md),
                      ScoutButton(
                        key: const ValueKey('add-manually'),
                        label: 'Add an application',
                        icon: Icons.add,
                        variant: ScoutButtonVariant.tonal,
                        onPressed: () => context.push('/application/new'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markApplied(ApplicationCardModel card) async {
    await ref.read(storeProvider).updateApplication(
          card.application.copyWith(
            status: ApplicationStatus.applied,
            appliedAt: DateTime.now(),
          ),
        );
  }
}

class _FollowUpPanel extends StatelessWidget {
  const _FollowUpPanel({
    required this.cards,
    required this.onReschedule,
    required this.onMarkSent,
    required this.onOpen,
  });

  final List<ApplicationCardModel> cards;
  final Future<void> Function(ApplicationCardModel) onReschedule;
  final Future<void> Function(ApplicationCardModel) onMarkSent;
  final void Function(ApplicationCardModel) onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = ScoutColors.of(context);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(ScoutSpace.md),
      decoration: BoxDecoration(
        color: colors.surfaceLow,
        borderRadius: BorderRadius.circular(ScoutRadius.lg),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.schedule_send, size: 16, color: colors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text('Upcoming follow-ups', style: text.titleSmall),
              ),
              ScoutBadge(
                label: '${cards.length} pending',
                tone: ScoutBadgeTone.tonal,
              ),
            ],
          ),
          const SizedBox(height: ScoutSpace.sm),
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(height: ScoutSpace.sm),
            _FollowUpRow(
              card: cards[i],
              now: now,
              onReschedule: () => onReschedule(cards[i]),
              onMarkSent: () => onMarkSent(cards[i]),
              onOpen: () => onOpen(cards[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _FollowUpRow extends StatelessWidget {
  const _FollowUpRow({
    required this.card,
    required this.now,
    required this.onReschedule,
    required this.onMarkSent,
    required this.onOpen,
  });

  final ApplicationCardModel card;
  final DateTime now;
  final VoidCallback onReschedule;
  final VoidCallback onMarkSent;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final application = card.application;
    final due = application.followUpAt!;
    final overdue = due.isBefore(now);
    final days = due.difference(now).inDays;

    return Container(
      padding: const EdgeInsets.all(ScoutSpace.sm),
      decoration: BoxDecoration(
        color: ScoutColors.of(context).card,
        borderRadius: BorderRadius.circular(ScoutRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: onOpen,
                      child: Text(
                        card.company,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelLarge,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      overdue
                          ? 'Overdue since ${formatShortDate(due)}'
                          : days <= 1
                              ? 'Follow-up due tomorrow'
                              : 'Follow-up in $days days (${formatShortDate(due)})',
                      style: text.bodySmall!.copyWith(
                        color: overdue
                            ? ScoutColors.of(context).error
                            : ScoutColors.of(context).primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (overdue)
                ScoutBadge(
                  label: '${now.difference(due).inDays}d late',
                  tone: ScoutBadgeTone.warning,
                )
              else
                ScoutBadge(
                  label: formatShortDate(due),
                  tone: ScoutBadgeTone.tonal,
                ),
            ],
          ),
          const SizedBox(height: ScoutSpace.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ScoutButton(
                label: 'Reschedule',
                dense: true,
                expand: false,
                onPressed: onReschedule,
              ),
              const SizedBox(width: ScoutSpace.xs + 2),
              ScoutButton(
                label: 'Mark sent',
                icon: Icons.done,
                dense: true,
                expand: false,
                variant: ScoutButtonVariant.primary,
                onPressed: onMarkSent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({
    super.key,
    required this.card,
    required this.onOpen,
    required this.onMarkApplied,
  });

  final ApplicationCardModel card;
  final VoidCallback onOpen;
  final VoidCallback onMarkApplied;

  ScoutBadgeTone _toneFor(ApplicationStatus status) => switch (status) {
        ApplicationStatus.interview => ScoutBadgeTone.info,
        ApplicationStatus.offer => ScoutBadgeTone.soft,
        ApplicationStatus.rejected => ScoutBadgeTone.warning,
        ApplicationStatus.closed => ScoutBadgeTone.tonal,
        _ => ScoutBadgeTone.tonal,
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final application = card.application;
    final date = application.appliedAt ?? application.createdAt;
    final subtitle = application.status == ApplicationStatus.planToApply
        ? '${card.company}, added ${formatShortAgo(application.createdAt)}'
        : '${card.company}, ${application.status.label.toLowerCase()} '
            '· ${formatShortDate(date)}';

    return ScoutCard(
      onTap: onOpen,
      padding: const EdgeInsets.all(ScoutSpace.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: ScoutSpace.sm),
          if (application.status == ApplicationStatus.planToApply)
            ScoutButton(
              label: 'Mark applied',
              dense: true,
              expand: false,
              onPressed: onMarkApplied,
            )
          else
            ScoutBadge(
              label: application.status.label,
              tone: _toneFor(application.status),
            ),
        ],
      ),
    );
  }
}
