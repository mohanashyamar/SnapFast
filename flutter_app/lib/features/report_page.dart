import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db.dart';
import '../domain/progress_report.dart';
import '../platform/report_pdf.dart';
import '../platform/share_sheet.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_pages.dart';

class ReportPage extends ConsumerStatefulWidget {
  const ReportPage({super.key, this.now});

  final DateTime? now;

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage> {
  int days = 7;
  String? notice;
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final gentle = settings.gentle;
    final now = widget.now ?? DateTime.now();
    final report = _draft(now, gentle);
    return MePage(
      title: ReportCopy.title,
      children: [
        Text(ReportCopy.lead, style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in [7, 14, 30])
              PillButton(
                key: Key('report-range-$choice'),
                label: ReportCopy.range(choice, gentle: gentle),
                selected: days == choice,
                onPress: () => setState(() => days = choice),
              ),
          ],
        ),
        const SizedBox(height: 12),
        HairlineCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in report.sections)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(line, key: line == ProgressReport.disclaimer ? const Key('report-disclaimer') : null, style: SnapType.body),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SnapButton(
          key: const Key('report-share'),
          label: ReportCopy.share,
          onPress: busy ? null : () => unawaited(_share(report)),
        ),
        if (notice != null) ...[
          const SizedBox(height: 8),
          Text(notice!, key: const Key('report-notice'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
        ],
      ],
    );
  }

  Future<void> _share(ProgressReport report) async {
    setState(() => busy = true);
    final bytes = await ReportPdf.bytes(report);
    final opened = await ReportShare.send(bytes);
    if (mounted) {
      setState(() {
        busy = false;
        notice = opened ? ReportCopy.saved : ReportCopy.failed;
      });
    }
  }

  ProgressReport _draft(DateTime now, bool gentle) {
    final start = DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1));
    bool inRange(int ms) => !DateTime.fromMillisecondsSinceEpoch(ms).isBefore(start);
    final fasts = ref.watch(fastsProvider).asData?.value ?? const <FastRow>[];
    final meals = ref.watch(mealsProvider).asData?.value ?? const <MealRow>[];
    final weights = ref.watch(weightsProvider).asData?.value ?? const <WeightRow>[];
    final checks = ref.watch(checkInsProvider).asData?.value ?? const <CheckInRow>[];
    final series = [for (final row in weights) if (inRange(row.timestamp)) row.kg];
    return ReportDraft.compose(
      days: days,
      gentle: gentle,
      fasts: fasts.where((row) => inRange(row.startMs)).length,
      meals: meals.where((row) => inRange(row.timestamp)).length,
      checkIns: checks.where((row) => inRange(row.timestamp)).length,
      weight: series,
    );
  }
}
