import 'package:flutter/material.dart';

import '../api.dart';
import '../customer.dart';
import '../theme.dart';
import '../widgets.dart';

/// Beri bintang dan komentar. Menutup dengan [Booking] terbaru bila terkirim.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.booking});

  final Booking booking;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

const _ratingLabels = [
  'Tidak puas',
  'Kurang puas',
  'Cukup',
  'Puas',
  'Sangat puas',
];

class _ReviewScreenState extends State<ReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _comment = TextEditingController();
  final _tags = <ReviewTag>{};
  int? _rating;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_loading || !validateForm(_formKey)) return;
    final rating = _rating;
    if (rating == null) {
      setState(() => _error = 'Pilih jumlah bintang dulu.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final updated = await customer.review(
        widget.booking.id,
        rating: rating,
        tags: _tags,
        comment: _comment.text,
      );
      if (mounted) closeScreen(context, updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rating = _rating;
    return AppScreen(
      title: 'Beri ulasan',
      subtitle: '${widget.booking.mitraName}, ${widget.booking.title}',
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                const SectionTitle('Bagaimana sesi Anda?'),
                Row(
                  spacing: 4,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Expanded(
                        child: _Star(
                          number: i,
                          filled: rating != null && i <= rating,
                          selected: i == rating,
                          onTap: () => setState(() {
                            _rating = i;
                            _error = null;
                          }),
                        ),
                      ),
                  ],
                ),
                // Dibacakan lewat bintangnya, jangan dua kali.
                ExcludeSemantics(
                  child: Text(
                    rating == null
                        ? 'Ketuk satu bintang'
                        : '$rating dari 5, ${_ratingLabels[rating - 1]}',
                    style: appText(17, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                const SectionTitle('Apa yang Anda suka?'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in ReviewTag.values)
                      ChoiceTile(
                        label: tag.label,
                        selected: _tags.contains(tag),
                        onTap: () =>
                            setState(() => _tags.remove(tag) || _tags.add(tag)),
                      ),
                  ],
                ),
              ],
            ),
            AppTextField(
              label: 'Komentar, boleh dikosongkan',
              controller: _comment,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 5,
              validator: (v) => (v ?? '').trim().length > 500
                  ? 'Komentar maksimal 500 karakter.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        if (_error != null) Notice(_error!, error: true),
        AppButton(
          label: _loading ? 'Mengirim…' : 'Kirim ulasan',
          loading: _loading,
          onPressed: _send,
        ),
        AppButton(
          label: 'Lewati',
          style: AppButtonStyle.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _Star extends StatelessWidget {
  const _Star({
    required this.number,
    required this.filled,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final bool filled;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    semanticLabel: '$number dari 5 bintang, ${_ratingLabels[number - 1]}',
    selected: selected,
    color: AppColors.background,
    radius: AppRadius.input,
    onTap: onTap,
    child: SizedBox(
      height: 56,
      child: Icon(
        filled ? Icons.star_rounded : Icons.star_outline_rounded,
        size: 44,
        color: AppColors.plum,
      ),
    ),
  );
}
