import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'api.dart';
import 'customer.dart';
import 'mitra.dart';
import 'phone.dart';
import 'settings.dart';
import 'theme.dart';

/// Kerangka layar form: header plum, konten, lalu tombol di akhir konten.
/// Di layar dua panel ([isTwoPane]) headernya menjadi panel plum di kiri.
class AppScreen extends StatelessWidget {
  const AppScreen({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final wide = isTwoPane(context);
    final scroll = SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!wide) PlumHeader(title: title, subtitle: subtitle),
          ContentColumn(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: [
                body,
                Column(spacing: 12, children: actions),
              ],
            ),
          ),
          SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
    return Scaffold(
      body: PlumStatusBar(
        child: !wide
            ? scroll
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    // Grup fokus: selesaikan satu panel dulu, baru pindah.
                    child: FocusTraversalGroup(
                      child: PlumPanel(title: title, subtitle: subtitle),
                    ),
                  ),
                  Expanded(
                    flex: 7,
                    child: FocusTraversalGroup(
                      child: MediaQuery.removePadding(
                        context: context,
                        removeLeft: true,
                        child: Center(child: scroll),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Bidang plum tetap di belakang status bar, supaya ikon terangnya terbaca
/// walau header sudah bergulir keluar layar.
class PlumStatusBar extends StatelessWidget {
  const PlumStatusBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: AppColors.header,
          child: SizedBox(height: MediaQuery.paddingOf(context).top),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    ),
  );
}

/// Konten dibatasi lebarnya dan ditengahkan, aman dari takik kiri dan kanan.
/// Jarak bawah (bar gestur) ditambahkan sekali oleh pemakainya.
class ContentColumn extends StatelessWidget {
  const ContentColumn({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.maxWidth = 560,
  });

  final Widget child;
  final EdgeInsets padding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    bottom: false,
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding.add(const EdgeInsets.symmetric(horizontal: 20)),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}

/// Header plum dengan motif titik tekan di kanan atas. Motif punya tempat
/// sendiri, jadi tidak pernah lewat di belakang judul.
class PlumHeader extends StatelessWidget {
  const PlumHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.maxWidth = 560,
    this.child,
  });

  final String title;
  final String? subtitle;
  final double maxWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    const rings = PressureRings(size: 72);
    final text = _HeaderText(title: title, subtitle: subtitle, size: 30);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 21;
    return ColoredBox(
      color: AppColors.header,
      child: ContentColumn(
        maxWidth: maxWidth,
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_canGoBack(context)) ...[
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [_BackButton(), rings],
              ),
              const SizedBox(height: 12),
              text,
            ] else
              Row(
                spacing: 16,
                children: [
                  Expanded(child: text),
                  // Teks besar butuh seluruh lebar.
                  if (!largeText) rings,
                ],
              ),
            if (child != null) ...[const SizedBox(height: 20), child!],
          ],
        ),
      ),
    );
  }
}

/// Versi dua panel dari [PlumHeader]: setinggi layar, motifnya besar dan
/// keluar dari tepi kanan bawah.
class PlumPanel extends StatelessWidget {
  const PlumPanel({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.header,
    child: SafeArea(
      right: false,
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_canGoBack(context)) const _BackButton(),
                      const SizedBox(height: 8),
                      _HeaderText(
                        title: title,
                        subtitle: subtitle,
                        size: 40,
                        // Panel 5/12 layar dikurangi padding.
                        width:
                            MediaQuery.sizeOf(context).width * 5 / 12 -
                            64 -
                            MediaQuery.paddingOf(context).left,
                      ),
                    ],
                  ),
                ),
                const Expanded(
                  child: ClipRect(
                    child: CustomPaint(
                      painter: PressureRingsPainter(bleed: true),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _HeaderText extends StatelessWidget {
  const _HeaderText({
    required this.title,
    required this.size,
    this.subtitle,
    this.width,
  });

  final String title;
  final String? subtitle;
  final double size;
  final double? width;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      DisplayTitle(
        title,
        size: size,
        color: Colors.white,
        width: width,
        screenTitle: true,
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 8),
        Text(subtitle!, style: appText(16, color: AppColors.plum100)),
      ],
    ],
  );
}

/// Judul besar. Pembesaran teks dibatasi oleh ruang yang ada supaya kata
/// panjang seperti "Profesional" tidak terpotong di tengah.
class DisplayTitle extends StatelessWidget {
  const DisplayTitle(
    this.text, {
    super.key,
    required this.size,
    this.color,
    this.width,
    this.screenTitle = false,
  });

  final String text;
  final double size;
  final Color? color;

  /// Lebar yang tersedia. Default: lebar layar dikurangi padding.
  final double? width;

  /// Judul layar: dibacakan sebagai heading dan nama layar saat dibuka.
  final bool screenTitle;

  @override
  Widget build(BuildContext context) {
    final available = width ?? MediaQuery.sizeOf(context).width - 40;
    final title = Text(
      text,
      style: displayText(size, color: color),
      textScaler: MediaQuery.textScalerOf(context)
          .clamp(maxScaleFactor: (available * 0.154 / size).clamp(1.0, 1.6)),
    );
    if (!screenTitle) return title;
    final apple = switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };
    return Semantics(
      header: true,
      headingLevel: 1,
      // Sama seperti AppBar: VoiceOver tidak memakai nama route.
      namesRoute: apple ? null : true,
      child: title,
    );
  }
}

/// Pengguna meminta gerakan dikurangi. iOS melaporkannya lewat jalur terpisah
/// yang tidak masuk ke [MediaQuery.disableAnimationsOf].
bool reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;

bool _canGoBack(BuildContext context) =>
    ModalRoute.of(context)?.canPop ?? false;

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(-12, 0), // sejajarkan panah dengan tepi teks
      child: Tappable(
        semanticLabel: 'Kembali',
        color: Colors.transparent,
        focusColor: Colors.white,
        radius: AppRadius.button,
        onTap: () => Navigator.of(context).maybePop(),
        child: const SizedBox.square(
          dimension: 56,
          child: Icon(Icons.arrow_back, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

/// Permukaan yang bisa ditekan, dengan cincin fokus yang jelas untuk keyboard.
class Tappable extends StatefulWidget {
  const Tappable({
    super.key,
    required this.child,
    required this.onTap,
    required this.color,
    required this.radius,
    this.focusColor,
    this.borderColor,
    this.semanticLabel,
    this.selected,
    this.toggled,
  });

  final Widget child;
  final VoidCallback onTap;
  final Color color;
  final double radius;
  final Color? focusColor;
  final Color? borderColor;

  /// Bila diisi, menggantikan teks di dalam [child] untuk pembaca layar.
  final String? semanticLabel;
  final bool? selected;
  final bool? toggled;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    final side = _focused
        ? BorderSide(color: widget.focusColor ?? AppColors.ink, width: 4)
        : widget.borderColor == null
        ? BorderSide.none
        : BorderSide(color: widget.borderColor!, width: 1.5);
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: widget.semanticLabel,
        selected: widget.selected,
        toggled: widget.toggled,
        child: Material(
          color: widget.color,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: radius, side: side),
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: (v) => setState(() => _focused = v),
            child: ExcludeSemantics(
              excluding: widget.semanticLabel != null,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

enum AppButtonStyle {
  /// Aksi utama di latar terang.
  primary,

  /// Aksi kedua di latar terang.
  secondary,

  /// Aksi utama di atas plum.
  accent,
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonStyle style;

  /// Menampilkan indikator dan mengabaikan ketukan. Tombol tetap aktif supaya
  /// fokus keyboard dan pembaca layar tidak terlempar.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final (bg, pressed, fg, focus, border) = switch (style) {
      AppButtonStyle.primary => (
        AppColors.plum,
        AppColors.plumDark,
        AppColors.onPlum,
        AppColors.focusOnPlum,
        null,
      ),
      AppButtonStyle.secondary => (
        AppColors.background,
        AppColors.plum50,
        AppColors.plum,
        AppColors.ink,
        AppColors.line,
      ),
      AppButtonStyle.accent => (
        AppColors.kunyit,
        const Color(0xFFF2B632),
        AppColors.onKunyit,
        Colors.white,
        null,
      ),
    };
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: loading ? () {} : onPressed,
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(56, 60)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          foregroundColor: WidgetStatePropertyAll(fg),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.pressed) ||
                    s.contains(WidgetState.hovered)
                ? pressed
                : bg,
          ),
          side: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.focused)
                ? BorderSide(color: focus, width: 4)
                : border == null
                ? BorderSide.none
                : BorderSide(color: border, width: 1.5),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            if (loading)
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 3, color: fg),
                ),
              ),
            Flexible(
              child: Semantics(
                liveRegion: loading,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: appText(
                    18,
                    weight: FontWeight.w700,
                    color: fg,
                    height: 1.3,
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

/// Pesan di dalam halaman, bukan snackbar: tidak hilang sendiri, jadi
/// pengguna pembaca layar sempat membacanya.
class Notice extends StatefulWidget {
  const Notice(this.text, {super.key, this.error = false, this.live = false});

  final String text;
  final bool error;

  /// Hasil suatu aksi: dibacakan begitu muncul. Error selalu begitu.
  final bool live;

  @override
  State<Notice> createState() => _NoticeState();
}

class _NoticeState extends State<Notice> {
  @override
  void initState() {
    super.initState();
    if (!widget.error) return;
    // Form dikirim dari keyboard: pesannya bisa muncul di luar layar.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: widget.error || widget.live,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: widget.error ? AppColors.errorSoft : AppColors.plum50,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Icon(
            widget.error ? Icons.error_outline : Icons.info_outline,
            color: widget.error ? AppColors.error : AppColors.plum,
          ),
          Expanded(
            child: Text(
              widget.text,
              style: appText(
                16,
                weight: FontWeight.w500,
                color: widget.error ? AppColors.error : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Input berlabel. Labelnya selalu terlihat, tidak hanya placeholder.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.keyboardType,
    this.autofillHints,
    this.validator,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.maxLines = 1,
    this.suffixIcon,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;

  /// Lebih dari satu: isian tumbuh sampai sekian baris.
  final int maxLines;

  /// Petunjuk yang tetap terlihat saat mengetik.
  final String? helper;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final TextCapitalization textCapitalization;
  final bool obscureText;
  final Widget? suffixIcon;

  /// Isi pada field terakhir: tombol keyboard jadi "selesai" dan mengirim form.
  final VoidCallback? onSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  /// Dibacakan bersama isian, karena errorBuilder tidak menghubungkannya.
  String? _error;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Dibacakan lewat Semantics input di bawah, jangan dua kali.
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: appText(16, weight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: widget.label,
          hint: _error,
          child: TextFormField(
            controller: widget.controller,
            keyboardType: widget.keyboardType,
            autofillHints: widget.autofillHints,
            // Pesan error hilang begitu isian yang salah diperbaiki.
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            validator: (v) {
              final error = widget.validator?.call(v);
              if (error != _error) {
                // Validasi ulang terjadi saat build, jadi tunda setState.
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) setState(() => _error = error);
                });
              }
              return error;
            },
            textCapitalization: widget.textCapitalization,
            obscureText: widget.obscureText,
            minLines: widget.maxLines == 1 ? null : 2,
            maxLines: widget.maxLines,
            textInputAction: widget.maxLines > 1
                ? TextInputAction.newline
                : widget.onSubmitted == null
                ? TextInputAction.next
                : TextInputAction.done,
            onFieldSubmitted: widget.onSubmitted == null
                ? null
                : (_) => widget.onSubmitted!(),
            style: appText(18, weight: FontWeight.w500),
            errorBuilder: (_, message) => FieldError(message),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: appText(18, color: AppColors.inkMuted),
              hintMaxLines: 2,
              helperText: widget.helper,
              helperMaxLines: 3,
              helperStyle: appText(15, color: AppColors.inkMuted),
              suffixIcon: widget.suffixIcon,
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              enabledBorder: border(AppColors.line, 1.5),
              focusedBorder: border(AppColors.plum, 4),
              errorBorder: border(AppColors.error, 2),
              focusedErrorBorder: border(AppColors.error, 4),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pesan salah di bawah satu isian.
class FieldError extends StatelessWidget {
  const FieldError(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Icon(Icons.error_outline, size: 20, color: AppColors.error),
      Expanded(
        child: Text(
          message,
          style: appText(15, weight: FontWeight.w600, color: AppColors.error),
        ),
      ),
    ],
  );
}

/// [AppTextField] untuk password dengan tombol tampilkan/sembunyikan.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.helper,
    this.validator,
    this.autofillHints,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? helper;
  final FormFieldValidator<String>? validator;
  final Iterable<String>? autofillHints;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: widget.label,
    helper: widget.helper,
    controller: widget.controller,
    obscureText: _hidden,
    autofillHints: widget.autofillHints,
    validator: widget.validator,
    onSubmitted: widget.onSubmitted,
    suffixIcon: Padding(
      padding: const EdgeInsets.only(right: 4),
      child: IconButton(
        onPressed: () => setState(() => _hidden = !_hidden),
        tooltip: _hidden ? 'Tampilkan password' : 'Sembunyikan password',
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.square(48)),
          side: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.focused)
                ? BorderSide(color: AppColors.ink, width: 4)
                : null,
          ),
        ),
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: AppColors.plum,
        ),
      ),
    ),
  );
}

/// Motif "titik tekan": tekanan jempol di satu titik, melemah ke luar.
/// Dekorasi, tidak dibacakan pembaca layar.
class PressureRings extends StatelessWidget {
  const PressureRings({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: const PressureRingsPainter(),
  );
}

class PressureRingsPainter extends CustomPainter {
  const PressureRingsPainter({this.progress = 1, this.bleed = false});

  static const color = AppColors.kunyit;

  /// 0 = baru titik tengah, 1 = semua lingkaran.
  final double progress;

  /// Besar dan terpotong tepi kanan bawah, tanpa menyentuh tepi atas.
  final bool bleed;

  static const _rings = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final c = bleed
        ? Offset(size.width * 0.68, size.height * 0.6)
        : size.center(Offset.zero);
    final max = bleed
        ? math.min(size.height * 0.6, size.width * 0.68)
        : size.shortestSide / 2;
    canvas.drawCircle(c, max * 0.16, Paint()..color = color);
    for (var i = 1; i <= _rings; i++) {
      // Lingkaran muncul berurutan dari dalam ke luar.
      final t = (progress * _rings - (i - 1)).clamp(0.0, 1.0);
      if (t == 0) continue;
      final stroke = max * (0.085 - 0.016 * i);
      final target = max * (0.16 + 0.84 * i / _rings) - stroke / 2;
      canvas.drawCircle(
        c,
        target * (0.7 + 0.3 * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, stroke)
          ..color = color.withValues(alpha: t),
      );
    }
  }

  @override
  bool shouldRepaint(PressureRingsPainter old) =>
      old.progress != progress || old.bleed != bleed;
}

/// Validasi form lalu pindahkan fokus ke isian pertama yang salah.
bool validateForm(GlobalKey<FormState> key) {
  final invalid = key.currentState!.validateGranularly();
  if (invalid.isEmpty) return true;
  final field = invalid.first.context;
  Scrollable.ensureVisible(
    field,
    alignment: 0.2,
    duration: reduceMotion(field)
        ? Duration.zero
        : const Duration(milliseconds: 250),
  );
  FocusNode? input;
  void findInput(Element element) {
    final widget = element.widget;
    widget is EditableText
        ? input = widget.focusNode
        : element.visitChildren(findInput);
  }

  bool inField(FocusNode node) {
    var inside = false;
    node.context?.visitAncestorElements((e) => !(inside = e == field));
    return inside;
  }

  (field as Element).visitChildren(findInput);
  // Isian berupa pilihan tidak punya kolom teks: fokus ke pilihan pertamanya.
  input ??= FocusScope.of(field).traversalDescendants
      .where(inField)
      .firstOrNull;
  input?.requestFocus();
  return false;
}

/// Tutup layar ini setelah aksinya berhasil. `pop` saja akan menutup layar lain
/// bila pengguna sudah menutup layar ini, atau membuka layar di atasnya.
void closeScreen(BuildContext context, [Object? result]) {
  final route = ModalRoute.of(context)!;
  if (route.isCurrent) {
    Navigator.of(context).pop(result);
  } else if (route.isActive) {
    Navigator.of(context).removeRoute(route);
  }
}

/// Kata pertama dari nama di [session], untuk sapaan.
String firstName(Session? session, {required String fallback}) {
  final name = session?.fullName.trim() ?? '';
  return name.isEmpty ? fallback : name.split(RegExp(r'\s+')).first;
}

/// Buang data dan pengaturan akun sebelumnya.
void clearAccountData() {
  mitra = MitraStore();
  customer = CustomerStore();
  settings.reset();
}

/// Hapus sesi dan datanya, lalu kembali ke halaman masuk. [message] ditampilkan
/// di sana.
void signOut(BuildContext context, {String? message}) {
  session = null;
  clearAccountData();
  Navigator.of(context)
      .pushNamedAndRemoveUntil('/login', (_) => false, arguments: message);
}

/// Validasi email sederhana, dipakai register & login.
String? validEmail(String? v) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim())
    ? null
    : 'Masukkan email yang valid.';

/// Satu fakta yang paling penting di layar: label, nilai besar, keterangan.
class BigFact extends StatelessWidget {
  const BigFact({
    super.key,
    required this.label,
    required this.value,
    this.title,
    this.note,
    this.size = 56,
  });

  final String label;
  final String value;
  final String? title;
  final String? note;
  final double size;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: appText(16, weight: FontWeight.w600, color: AppColors.plum),
        ),
        // Bisa berada di setengah layar, jadi pakai lebar kolomnya.
        LayoutBuilder(
          builder: (_, box) =>
              DisplayTitle(value, size: size, width: box.maxWidth),
        ),
        if (title != null) ...[
          const SizedBox(height: 4),
          Text(title!, style: appText(20, weight: FontWeight.w600)),
        ],
        if (note != null)
          Text(note!, style: appText(17, color: AppColors.inkMuted)),
      ],
    ),
  );
}

/// Baris label dan nilai. Nilai turun ke baris baru bila tidak muat.
class LedgerRow extends StatelessWidget {
  const LedgerRow(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        children: [
          Text(label, style: appText(17, color: AppColors.inkMuted)),
          Text(value, style: appText(20, weight: FontWeight.w700)),
        ],
      ),
    ),
  );
}

/// Judul bagian di dalam halaman, dibacakan sebagai heading.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    headingLevel: 2,
    child: Text(text, style: appText(20, weight: FontWeight.w700)),
  );
}

/// Panel lembut untuk informasi yang bukan tombol.
class SoftPanel extends StatelessWidget {
  const SoftPanel({super.key, required this.title, this.note});
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.plum50,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: appText(18, weight: FontWeight.w700)),
          if (note != null)
            Text(note!, style: appText(16, color: AppColors.inkMuted)),
        ],
      ),
    ),
  );
}

/// Satu pilihan dari beberapa. Yang terpilih memakai bidang plum.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Tappable(
    semanticLabel: semanticLabel ?? label,
    selected: selected,
    color: selected ? AppColors.plum : AppColors.surface,
    borderColor: selected ? null : AppColors.line,
    focusColor: selected ? AppColors.focusOnPlum : AppColors.ink,
    radius: AppRadius.input,
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 56, minWidth: 60),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: appText(
            16,
            weight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.onPlum : AppColors.ink,
            height: 1.3,
          ),
        ),
      ),
    ),
  );
}

/// Jalan pintas ke kontak pendamping. Hanya di beranda, dan di pesanan yang harus
/// didatangi.
class HelpButton extends StatelessWidget {
  const HelpButton({super.key});

  @override
  Widget build(BuildContext context) => AppButton(
    label: 'Bantuan pendamping',
    style: AppButtonStyle.secondary,
    onPressed: () => Navigator.of(context).pushNamed('/mitra/bantuan'),
  );
}

/// Tombol di halaman konten tidak melar selebar layar desktop.
class NarrowBox extends StatelessWidget {
  const NarrowBox({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 400),
    child: child,
  );
}

class AppIcon extends StatelessWidget {
  const AppIcon(this.name, this.size, this.color, {super.key});
  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/$name.svg',
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}

/// Tampilan saat data dimuat atau gagal. [child] muncul begitu data ada.
class DataView extends StatelessWidget {
  const DataView({
    super.key,
    required this.loaded,
    required this.error,
    required this.onRetry,
    required this.child,
  });

  final bool loaded;
  final String? error;
  final VoidCallback onRetry;
  final WidgetBuilder child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 24,
    children: [
      if (error != null) ...[
        Notice(error!, error: true),
        NarrowBox(
          child: AppButton(
            label: 'Coba lagi',
            style: AppButtonStyle.secondary,
            onPressed: onRetry,
          ),
        ),
      ],
      if (loaded)
        child(context)
      else if (error == null)
        Semantics(
          liveRegion: true,
          child: Row(
            spacing: 16,
            children: [
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 4,
                    color: AppColors.plum,
                  ),
                ),
              ),
              Expanded(child: Text('Memuat data', style: appText(18))),
            ],
          ),
        ),
    ],
  );
}

/// Pilih satu hari, mulai dari hari ini.
class DayPicker extends StatelessWidget {
  const DayPicker({
    super.key,
    required this.days,
    required this.selected,
    required this.onSelected,
  });

  final int days;
  final int selected;
  final ValueChanged<int> onSelected;

  /// "Hari ini, Rabu, 30 Desember"
  static String longName(int day) {
    final d = dayFromNow(day);
    final name = '${dayName(d)}, ${d.day} ${monthName(d)}';
    return day == 0 ? 'Hari ini, $name' : name;
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (var i = 0; i < days; i++)
        ChoiceTile(
          label:
              '${dayName(dayFromNow(i)).substring(0, 3)}\n'
              '${dayFromNow(i).day}',
          semanticLabel: longName(i),
          selected: i == selected,
          onTap: () => onSelected(i),
        ),
    ],
  );
}

/// Satu pesanan di daftar. Ketuk untuk membuka detailnya.
class OrderTile extends StatelessWidget {
  const OrderTile(this.order, {super.key});
  final Order order;

  @override
  Widget build(BuildContext context) => Tappable(
    color: AppColors.surface,
    borderColor: AppColors.line,
    radius: AppRadius.card,
    onTap: () =>
        Navigator.of(context)
            .pushNamed('/mitra/pesanan/detail', arguments: order.id),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          DisplayTitle(clock(order.scheduledAt), size: 32),
          Text(order.title, style: appText(18, weight: FontWeight.w600)),
          Text(
            '${order.customerName}, ${dayAndClock(order.scheduledAt)}',
            style: appText(17, color: AppColors.inkMuted),
          ),
          Text(
            'Lihat detail',
            style: appText(16, weight: FontWeight.w700, color: AppColors.plum),
          ),
        ],
      ),
    ),
  );
}

/// Isi kotak pendamping: nama, hubungan, nomor, lalu [action] di bawahnya.
class CompanionInfo extends StatelessWidget {
  const CompanionInfo(this.companion, {super.key, required this.action});

  final Companion companion;
  final Widget action;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(companion.name, style: appText(20, weight: FontWeight.w700)),
        Text(companion.relation, style: appText(17, color: AppColors.inkMuted)),
        Text(
          phoneGroups(companion.phone),
          semanticsLabel: spokenPhone(companion.phone),
          style: appText(18, weight: FontWeight.w600),
        ),
        action,
      ],
    ),
  );
}
