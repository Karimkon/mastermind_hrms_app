import 'package:flutter/material.dart';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';

import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../core/providers/recruitment_provider.dart';
import '../../core/services/text_safe.dart';
import '../../widgets/user_avatar.dart';

/// A candidate's profile.
///
/// "View Profile" sat in the menu on this screen and was explicitly skipped
/// by its own handler — `if (action != 'view')` — so the one item a recruiter
/// reaches for did nothing at all while the six status changes beside it
/// worked. The API has had candidatesShow all along.
class CandidateDetailSheet extends ConsumerWidget {
  final int candidateId;

  const CandidateDetailSheet({super.key, required this.candidateId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(candidateDetailProvider(candidateId));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            detail.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'That profile could not be loaded. Pull down to try again.',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
              data: (c) => _Body(candidate: c),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final Map<String, dynamic> candidate;

  const _Body({required this.candidate});

  @override
  Widget build(BuildContext context) {
    final interviews = List<Map<String, dynamic>>.from(candidate['interviews'] ?? []);
    final documents = List<Map<String, dynamic>>.from(candidate['documents'] ?? []);
    final resume = candidate['resume_url'] as String?;

    return Flexible(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(
                  name: candidate['name'] as String?,
                  radius: 22,
                  backgroundColor: AppColors.infoLight,
                  foregroundColor: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        candidate['name'] as String? ?? 'Candidate',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      if (candidate['job_title'] != null)
                        Text(
                          candidate['job_title'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                    ],
                  ),
                ),
                if (candidate['status'] != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.infoLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      capitalise(candidate['status'] as String),
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.cardBorder),

            _Row(label: 'Email', value: candidate['email'] as String? ?? '—'),
            _Row(label: 'Phone', value: candidate['phone'] as String? ?? '—'),
            _Row(label: 'Score', value: '${candidate['score'] ?? 0}'),
            if (candidate['offer_amount'] != null)
              _Row(label: 'Offer', value: '${candidate['offer_amount']}'),

            if ((candidate['notes'] as String?)?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 10),
              const _Heading('NOTES'),
              const SizedBox(height: 6),
              Text(
                candidate['notes'] as String,
                style: const TextStyle(
                    fontSize: 13, height: 1.5, color: AppColors.textSecondary),
              ),
            ],

            if (interviews.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _Heading('INTERVIEWS'),
              const SizedBox(height: 6),
              for (final i in interviews)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.event_rounded,
                          size: 15, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${capitalise(i['type']?.toString() ?? 'Interview')}'
                              '${i['interviewer'] != null ? ' · ${i['interviewer']}' : ''}',
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              [
                                if (i['scheduled_at'] != null)
                                  _date(i['scheduled_at'].toString()),
                                if (i['status'] != null) capitalise(i['status'].toString()),
                                if (i['rating'] != null) 'rated ${i['rating']}',
                              ].join(' · '),
                              style: const TextStyle(
                                  fontSize: 11.5, color: AppColors.textMuted),
                            ),
                            if ((i['feedback'] as String?)?.trim().isNotEmpty == true)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  i['feedback'] as String,
                                  style: const TextStyle(
                                      fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],

            if (resume != null || documents.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _Heading('DOCUMENTS'),
              const SizedBox(height: 8),
              if (resume != null)
                _DocButton(
                  label: 'Open CV',
                  path: '${ApiConstants.recruitmentCandidates}/${candidate['id']}/cv',
                  fileName: 'cv-${candidate['id']}',
                ),
              for (final d in documents)
                if (d['id'] != null)
                  _DocButton(
                    label: (d['label'] ?? d['type'] ?? 'Document').toString(),
                    path: '/recruitment/application-documents/${d['id']}',
                    fileName: 'document-${d['id']}',
                    hint: d['size']?.toString(),
                  ),
            ],

            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _date(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    final l = d.toLocal();
    return '${l.day}/${l.month}/${l.year} ${l.hour.toString().padLeft(2, '0')}:'
        '${l.minute.toString().padLeft(2, '0')}';
  }
}

/// Fetches a document and opens it.
///
/// Downloaded through the authenticated client rather than handed to the
/// browser. These files are a stranger's CV, certificates and police letter,
/// served by a controller that checks who is asking — and the browser does
/// not carry the app's token, so a plain link would land on the login page.
class _DocButton extends StatefulWidget {
  final String label;
  final String path;
  final String fileName;
  final String? hint;

  const _DocButton({
    required this.label,
    required this.path,
    required this.fileName,
    this.hint,
  });

  @override
  State<_DocButton> createState() => _DocButtonState();
}

class _DocButtonState extends State<_DocButton> {
  bool _busy = false;

  Future<void> _open() async {
    setState(() => _busy = true);

    try {
      final res = await ApiService.dio.get(
        widget.path,
        options: Options(responseType: ResponseType.bytes),
      );

      // Keep the server's extension where it gave one: a PDF opened as a
      // bare file picks no application on iOS.
      final type = res.headers.value('content-type') ?? '';
      final ext = type.contains('pdf')
          ? '.pdf'
          : type.contains('png')
              ? '.png'
              : type.contains('jpeg') || type.contains('jpg')
                  ? '.jpg'
                  : '';

      final file = File('${Directory.systemTemp.path}/${widget.fileName}$ext');
      await file.writeAsBytes(res.data as List<int>);

      await OpenFilex.open(file.path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That document could not be opened.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: OutlinedButton.icon(
        onPressed: _busy ? null : _open,
        icon: _busy
            ? const SizedBox(
                width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.description_outlined, size: 17),
        label: Align(
          alignment: Alignment.centerLeft,
          child: Text(widget.hint == null ? widget.label : '${widget.label}  ·  ${widget.hint}'),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: AppColors.textMuted,
        ),
      );
}

class _Row extends StatelessWidget {
  final String label;
  final String value;

  const _Row({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.textSecondary)),
          ),
          Expanded(
            flex: 5,
            child: Text(value,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
