import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/scout_ui.dart';
import '../../data/app_store.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

/// Compact recommendation row, following the Stitch Jobs screen.
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.model,
    this.onSave,
    this.onReject,
    this.onPlanToApply,
    this.onReportExpired,
  });

  final JobCardModel model;
  final VoidCallback? onSave;
  final VoidCallback? onReject;
  final VoidCallback? onPlanToApply;

  /// Long-press action — "report expired" is available on every job row.
  final VoidCallback? onReportExpired;

  Job get job => model.job;
  JobMatch get match => model.match;

  @override
  Widget build(BuildContext context) {
    final colors = ScoutColors.of(context);
    final text = Theme.of(context).textTheme;
    final saved = match.isSaved;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: onReportExpired,
      child: ScoutCard(
        onTap: () => context.push('/job/${job.id}'),
        padding: const EdgeInsets.symmetric(
          horizontal: ScoutSpace.md,
          vertical: ScoutSpace.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    job.company,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: ScoutSpace.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: ScoutSpace.sm,
                vertical: ScoutSpace.xs,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceLow,
                borderRadius: BorderRadius.circular(ScoutRadius.pill),
              ),
              child: Text(
                '${match.matchScore}%',
                style: text.labelMedium,
              ),
            ),
            IconButton(
              key: ValueKey('save-${job.id}'),
              tooltip: saved ? 'Already saved' : 'Save job',
              onPressed: saved ? null : onSave,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                saved ? Icons.bookmark : Icons.bookmark_border,
                color: colors.primary,
              ),
            ),
            if (onReject != null || onReportExpired != null)
              PopupMenuButton<String>(
                tooltip: 'More job actions',
                onSelected: (action) {
                  if (action == 'pass') onReject?.call();
                  if (action == 'expired') onReportExpired?.call();
                },
                itemBuilder: (context) => [
                  if (onReject != null)
                    PopupMenuItem(
                      key: ValueKey('reject-${job.id}'),
                      value: 'pass',
                      child: const Text('Not interested'),
                    ),
                  if (onReportExpired != null)
                    const PopupMenuItem(
                      value: 'expired',
                      child: Text('Report expired'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Shared "report expired" confirmation (available on every job row).
Future<void> confirmReportExpired(
    BuildContext context, AppStore store, Job job) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Report expired job?'),
      content: Text(
        '"${job.title}" at ${job.company} will be flagged as expired and kept '
        'out of future recommendations. This never auto-applies or contacts '
        'the employer.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const ValueKey('confirm-report-expired'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Report expired'),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    await store.reportExpired(job.id);
  }
}
