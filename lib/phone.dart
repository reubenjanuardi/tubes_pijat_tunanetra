import 'package:url_launcher/url_launcher.dart';

/// Membuka aplikasi lain. Diganti di test.
Future<bool> Function(Uri) openUrl = launchUrl;

/// Buka aplikasi telepon dengan nomor yang sudah terisi. Pengguna sendiri yang
/// menekan panggil. false: tidak ada aplikasi telepon.
Future<bool> openDialer(String phone) async {
  try {
    return await openUrl(Uri(scheme: 'tel', path: phone));
  } catch (_) {
    return false;
  }
}

/// "0812 3456 7890"
String phoneGroups(String phone) =>
    phone.replaceAllMapped(RegExp('.{4}(?=.)'), (m) => '${m[0]} ');

/// Dibacakan per angka, bukan "delapan ratus dua belas".
String spokenPhone(String phone) => phone.split('').join(' ');
