import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/ui/scout_ui.dart';
import '../../core/utils/formatters.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'job_card.dart';
import 'search_on_sites.dart';

/// "Today's Recommendations" — a short ranked list, not a feed (PRD §6.2).
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  bool _showAll = false;

  Future<void> _refresh() async {
    final result = await refreshScout(ref);
    if (!mounted) return;
    showFeedRefreshFeedback(
      context,
      isLive: result.isLive,
      fetched: result.fetched,
      inserted: result.inserted,
      duplicatesDiscarded: result.duplicatesDiscarded,
      storedJobs: result.storedJobs,
      visibleJobs: result.visibleJobs,
      errors: result.errors,
    );
  }

  Future<void> _openSearch(String keywords) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (context) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Text(
                'Search other job sites',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: ScoutSpace.sm),
              SearchOnSites(
                initialKeywords: keywords,
                initiallyExpanded: true,
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final colors = ScoutColors.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    final prefs =
        ref.watch(prefsProvider).valueOrNull ?? const NotificationPrefs();
    final store = ref.read(storeProvider);
    final picks = today.valueOrNull ?? const <JobCardModel>[];
    final keywords = profile?.targetRoles.isNotEmpty == true
        ? profile!.targetRoles.first
        : '';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(ScoutRadius.xl),
              ),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Align(
                        alignment: Alignment.topRight,
                        child: ScoutAvatar(
                          name: profile?.name ?? 'Remote Scout',
                          size: 40,
                          tone: colors.card,
                        ),
                      ),
                      Center(
                        child: Image.asset(
                          'assets/illustrations/worldwide.jpeg',
                          width: 210,
                          height: 112,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Text(
                        '${picks.length} new today',
                        style:
                            text.bodySmall?.copyWith(color: colors.onPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Remote jobs',
                        style: GoogleFonts.lobster(
                          fontSize: 32,
                          height: 38 / 32,
                          color: colors.onPrimary,
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    right: 0,
                    bottom: -14,
                    child: Material(
                      color: colors.card,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: IconButton(
                        tooltip: 'Search other job sites',
                        onPressed: () => _openSearch(keywords),
                        color: colors.primary,
                        icon: const Icon(Icons.search),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: today.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (error, _) => const Center(
                  child: ScoutEmptyState(
                    icon: Icons.cloud_off_outlined,
                    message:
                        'We could not load your matches. Pull down to retry.',
                  ),
                ),
                data: (_) => RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      ScoutSpace.lg,
                      0,
                      ScoutSpace.lg,
                      ScoutSpace.xl,
                    ),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child:
                                Text('Best matches', style: text.titleMedium),
                          ),
                          if (picks.length > 4)
                            TextButton(
                              onPressed: () =>
                                  setState(() => _showAll = !_showAll),
                              child: Text(_showAll ? 'Show less' : 'See all'),
                            ),
                        ],
                      ),
                      const SizedBox(height: ScoutSpace.sm),
                      if (picks.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: ScoutSpace.lg),
                          child: ScoutEmptyState(
                            icon: Icons.travel_explore,
                            message: 'No high-match jobs today.\n'
                                'We’ll check again at '
                                '${formatTimeOfDay(prefs.digestTime)}.',
                          ),
                        )
                      else
                        for (final model in (_showAll ? picks : picks.take(4)))
                          Padding(
                            padding:
                                const EdgeInsets.only(bottom: ScoutSpace.sm),
                            child: JobCard(
                              model: model,
                              onSave: () => store.saveMatch(model.match.id),
                              onReject: () => store.rejectMatch(model.match.id),
                              onReportExpired: () => confirmReportExpired(
                                context,
                                store,
                                model.job,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
