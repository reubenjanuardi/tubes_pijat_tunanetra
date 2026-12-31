import 'package:flutter/material.dart';

import '../api.dart';
import '../mitra.dart';
import '../widgets.dart';

/// Tambah, ubah, atau hapus satu pendamping. Menutup dengan pesan hasilnya.
class CompanionScreen extends StatefulWidget {
  const CompanionScreen({super.key, this.id});

  /// null: pendamping baru.
  final int? id;

  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _relation = TextEditingController();
  final _phone = TextEditingController();

  /// Yang tersimpan di server. null: pendamping baru, atau masih dimuat.
  Companion? _saved;
  String? _loadError;
  String? _actionError;
  bool _busy = false;
  bool _confirmDelete = false;

  bool get _isNew => widget.id == null;

  @override
  void initState() {
    super.initState();
    if (!_isNew) _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _relation.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final companion = await fetchCompanion(widget.id!);
      if (!mounted) return;
      _name.text = companion.name;
      _relation.text = companion.relation;
      _phone.text = companion.phone;
      setState(() => _saved = companion);
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    }
  }

  /// Aturannya sama dengan server.
  static String? _validText(String? v, String label, int max) {
    final length = (v ?? '').trim().length;
    if (length == 0) return '$label wajib diisi.';
    return length > max ? '$label maksimal $max karakter.' : null;
  }

  static String? _validPhone(String? v) {
    final phone = (v ?? '').replaceAll(RegExp(r'[\s().-]'), '');
    if (phone.isEmpty) return 'Nomor HP wajib diisi.';
    return RegExp(r'^\+?[0-9]{8,15}$').hasMatch(phone)
        ? null
        : 'Nomor HP harus 8 sampai 15 angka.';
  }

  /// Jalankan aksi ke server, lalu tutup layar dengan pesan [result].
  Future<void> _run(Future<void> Function() action, String result) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await action();
      if (mounted) closeScreen(context, result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _actionError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !validateForm(_formKey)) return;
    final companion = Companion(
      id: widget.id,
      name: _name.text.trim(),
      relation: _relation.text.trim(),
      phone: _phone.text,
    );
    await _run(
      () => mitra.saveCompanion(companion),
      '${companion.name} disimpan.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = _isNew || _saved != null;
    return AppScreen(
      title: _isNew ? 'Tambah pendamping' : 'Ubah pendamping',
      body: DataView(
        loaded: ready,
        error: _loadError,
        onRetry: _load,
        child: (_) => _form(),
      ),
      actions: [
        if (_actionError != null) Notice(_actionError!, error: true),
        if (ready) ..._actions(),
      ],
    );
  }

  Widget _form() => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        AppTextField(
          label: 'Nama',
          controller: _name,
          keyboardType: TextInputType.name,
          textCapitalization: TextCapitalization.words,
          validator: (v) => _validText(v, 'Nama', 100),
        ),
        AppTextField(
          label: 'Hubungan dengan Anda',
          helper: 'Misalnya kakak, tetangga, atau relawan.',
          controller: _relation,
          textCapitalization: TextCapitalization.sentences,
          validator: (v) => _validText(v, 'Hubungan', 50),
        ),
        AppTextField(
          label: 'Nomor HP',
          controller: _phone,
          keyboardType: TextInputType.phone,
          validator: _validPhone,
          onSubmitted: _save,
        ),
      ],
    ),
  );

  List<Widget> _actions() => _confirmDelete
      ? [
          Notice(
            'Hapus ${_saved!.name} dari pendamping Anda? Tidak bisa '
            'dikembalikan.',
            live: true,
          ),
          AppButton(
            label: _busy ? 'Menghapus…' : 'Ya, hapus',
            loading: _busy,
            onPressed: () => _run(
              () => mitra.removeCompanion(_saved!),
              '${_saved!.name} dihapus.',
            ),
          ),
          AppButton(
            label: 'Batal',
            style: AppButtonStyle.secondary,
            onPressed: () => setState(() => _confirmDelete = false),
          ),
        ]
      : [
          AppButton(
            label: _busy ? 'Menyimpan…' : 'Simpan pendamping',
            loading: _busy,
            onPressed: _save,
          ),
          if (!_isNew)
            AppButton(
              label: 'Hapus pendamping',
              style: AppButtonStyle.secondary,
              onPressed: () => setState(() => _confirmDelete = true),
            ),
        ];
}
