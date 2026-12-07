import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/recruitment_provider.dart';
import '../../core/models/recruitment_model.dart';
import '../../core/services/text_safe.dart';

class JobsScreen extends ConsumerStatefulWidget {
  const JobsScreen({super.key});

  @override
  ConsumerState<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends ConsumerState<JobsScreen> {
  final _searchCtrl = TextEditingController();
  String _statusFilter = 'open';

  String get _paramsKey {
    final parts = <String>['status=$_statusFilter'];
    if (_searchCtrl.text.isNotEmpty) parts.add('search=${_searchCtrl.text}');
    return parts.join('&');
  }

  @override
  Widget build(BuildContext context) {
    final jobsAsync = ref.watch(jobsProvider(_paramsKey));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A Wrap, not a Row. The Spacer below made this look safe: it
          // absorbs leftover width, but when the children already exceed the
          // screen there is no leftover, the Spacer collapses, and the Row
          // overflows - which is what painted the striped bars on Attendance.
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: MediaQuery.sizeOf(context).width < 560
                    ? MediaQuery.sizeOf(context).width - 48
                    : 240,
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search jobs...',
                    prefixIcon: Icon(Icons.search, size: 18, color: AppColors.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: _statusFilter,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'open', child: Text('Open')),
                  DropdownMenuItem(value: 'closed', child: Text('Closed')),
                  DropdownMenuItem(value: 'draft', child: Text('Draft')),
                  DropdownMenuItem(value: 'all', child: Text('All')),
                ],
                onChanged: (v) => setState(() => _statusFilter = v ?? 'open'),
              ),
              ElevatedButton.icon(
                onPressed: () => _showCreateJobDialog(context),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Post Job'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          jobsAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator())),
            error: (e, _) => Text('Error: $e'),
            data: (jobs) {
              if (jobs.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(60),
                    child: Column(
                      children: [
                        Icon(Icons.work_off_rounded, size: 48, color: AppColors.textMuted),
                        SizedBox(height: 12),
                        Text('No job postings found', style: TextStyle(color: AppColors.textMuted, fontSize: 15)),
                      ],
                    ),
                  ),
                );
              }
              return Column(children: jobs.map((j) => _JobCard(job: j)).toList());
            },
          ),
        ],
      ),
    );
  }

  void _showCreateJobDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => _CreateJobDialog(ref: ref));
  }
}

class _JobCard extends StatelessWidget {
  final JobPostingModel job;
  const _JobCard({required this.job});

  @override
  Widget build(BuildContext context) {
    final (statusBg, statusFg) = switch (job.status) {
      'open' => (AppColors.successLight, AppColors.success),
      'closed' => (AppColors.errorLight, AppColors.error),
      _ => (AppColors.warningLight, AppColors.warning),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.infoLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.work_rounded, color: AppColors.primary, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // A job title is as long as HR types it, and "CHEFS (Pastry
                // and Main Kitchen CDP)" ran straight under the status badge.
                // Bounded and ellipsised, so a long title shortens instead of
                // colliding with the column beside it.
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        job.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    if (job.referenceNumber != null) ...[
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          '· ${job.referenceNumber}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),

                // Wrap, not Row: three facts of unknown length on a phone
                // need somewhere to go, and "Plot 28A Katula Road, Kampala"
                // was overrunning the card.
                LayoutBuilder(
                  builder: (context, constraints) => Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (job.department != null)
                        _JobFact(
                          icon: Icons.corporate_fare_rounded,
                          label: job.department!,
                          maxWidth: constraints.maxWidth,
                        ),
                      if (job.employmentType != null)
                        _JobFact(
                          icon: Icons.schedule_rounded,
                          label: job.employmentType!.replaceAll('_', ' '),
                          maxWidth: constraints.maxWidth,
                        ),
                      if (job.location != null)
                        _JobFact(
                          icon: Icons.location_on_rounded,
                          label: job.location!,
                          maxWidth: constraints.maxWidth,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Bounded, so this column cannot be pushed into the title beside
          // it, and right-aligned so the badge keeps its edge.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 118),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(12)),
                  child: Text(capitalise(job.status),
                      style: TextStyle(color: statusFg, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 8),
                Text(
                  '${job.candidatesCount} candidate${job.candidatesCount == 1 ? '' : 's'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                if (job.deadline != null)
                  Text(
                    'Closes ${_jobDate(job.deadline!)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          PopupMenuButton<String>(
            onSelected: (action) {
              if (action == 'view') context.go('/recruitment/candidates?job=${job.id}');
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'view', child: Row(children: [Icon(Icons.people_rounded, size: 16, color: AppColors.primary), SizedBox(width: 8), Text('View Candidates')])),
            ],
            child: const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _CreateJobDialog extends ConsumerStatefulWidget {
  final WidgetRef ref;
  const _CreateJobDialog({required this.ref});

  @override
  ConsumerState<_CreateJobDialog> createState() => _CreateJobDialogState();
}

class _CreateJobDialogState extends ConsumerState<_CreateJobDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _reqCtrl = TextEditingController();
  String _type = 'full_time';
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Post a Job', style: TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 600,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Job Title'), validator: (v) => v?.isEmpty == true ? 'Required' : null),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextFormField(controller: _locationCtrl, decoration: const InputDecoration(labelText: 'Location'))),
                    const SizedBox(width: 12),
                    Expanded(child: DropdownButtonFormField<String>(
                      initialValue: _type,
                      decoration: const InputDecoration(labelText: 'Employment Type'),
                      items: const [
                        DropdownMenuItem(value: 'full_time', child: Text('Full Time')),
                        DropdownMenuItem(value: 'part_time', child: Text('Part Time')),
                        DropdownMenuItem(value: 'contract', child: Text('Contract')),
                        DropdownMenuItem(value: 'intern', child: Text('Internship')),
                      ],
                      onChanged: (v) => setState(() => _type = v ?? 'full_time'),
                    )),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(controller: _descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Job Description')),
                const SizedBox(height: 12),
                TextFormField(controller: _reqCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Requirements')),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading ? null : _submit,
          child: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Post Job'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final ok = await widget.ref.read(recruitmentActionsProvider.notifier).createJob({
      'title': _titleCtrl.text,
      'location': _locationCtrl.text,
      'employment_type': _type,
      'description': _descCtrl.text,
      'requirements': _reqCtrl.text,
    });
    if (mounted) {
      Navigator.pop(context);
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Job posted'), backgroundColor: AppColors.success));
        widget.ref.invalidate(jobsProvider);
      }
    }
  }
}

/// One icon-and-label fact on a job card.
class _JobFact extends StatelessWidget {
  final IconData icon;
  final String label;

  /// How wide this fact may be.
  ///
  /// A Wrap hands its children unbounded width, so a fixed cap larger than
  /// the card still overflowed on a phone: the row could not shrink because
  /// nothing told it how much room there was. The card measures itself and
  /// passes the real number down.
  final double maxWidth;

  const _JobFact({required this.icon, required this.label, required this.maxWidth});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        // Capped so one very long address cannot take the whole row.
        ConstrainedBox(
          // 16 leaves room for the icon and its gap.
          constraints: BoxConstraints(maxWidth: (maxWidth - 16).clamp(24.0, 190.0)),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// A deadline a person can read.
///
/// The card printed the server's raw value, so a closing date showed as
/// "2026-11-20T00:00:00.000000Z" on the phone. Anything unparseable is
/// returned untouched rather than guessed at.
String _jobDate(String raw) {
  final parsed = DateTime.tryParse(raw);

  if (parsed == null) return raw;

  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  final d = parsed.toLocal();

  return '${d.day} ${months[d.month - 1]} ${d.year}';
}
