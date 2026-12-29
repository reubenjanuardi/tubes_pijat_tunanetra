import 'package:flutter/material.dart';

import '../api.dart';
import '../customer.dart';
import '../widgets.dart';

/// Isi atau ubah alamat kunjungan. Menutup dengan `true` bila tersimpan.
class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final _address = TextEditingController(text: customer.address);
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  String? _validAddress(String? v) {
    final length = (v ?? '').trim().length;
    if (length == 0) return 'Alamat wajib diisi.';
    return length > 200 ? 'Alamat maksimal 200 karakter.' : null;
  }

  Future<void> _save() async {
    if (_loading || !validateForm(_formKey)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await customer.saveAddress(_address.text);
      if (mounted) closeScreen(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppScreen(
    title: 'Alamat kunjungan',
    subtitle: 'Terapis datang ke alamat ini.',
    body: Form(
      key: _formKey,
      child: AppTextField(
        label: 'Alamat lengkap',
        helper: 'Tambahkan patokan, misalnya warna pagar.',
        controller: _address,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        autofillHints: const [AutofillHints.fullStreetAddress],
        maxLines: 5,
        validator: _validAddress,
      ),
    ),
    actions: [
      if (_error != null) Notice(_error!, error: true),
      AppButton(
        label: _loading ? 'Menyimpan…' : 'Simpan alamat',
        loading: _loading,
        onPressed: _save,
      ),
    ],
  );
}
