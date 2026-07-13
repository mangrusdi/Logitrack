import 'dart:async';
import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Mengecek apakah layanan lokasi perangkat aktif
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Mengecek status izin lokasi saat ini
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  /// Meminta izin lokasi ke pengguna
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  /// Mendapatkan posisi saat ini dengan akurasi tinggi
  Future<Position> getCurrentPosition() async {
    // 1. Cek layanan lokasi
    final serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Layanan lokasi tidak aktif. Silakan aktifkan GPS.');
    }

    // 2. Cek dan minta izin
    LocationPermission permission = await checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Izin lokasi ditolak. Tidak dapat mengakses GPS.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin lokasi ditolak permanen. Silakan aktifkan melalui pengaturan.',
      );
    }

    // 3. Dapatkan posisi dengan timeout (maks 30 detik)
    // LocationAccuracy.high membutuhkan koneksi satelit GPS
    // yang bisa lambat di dalam ruangan
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 30));
      return position;
    } on TimeoutException {
      throw Exception(
        'Waktu mendapatkan lokasi habis. Pastikan Anda berada di luar ruangan '
        'dengan sinyal GPS yang baik, lalu coba lagi.',
      );
    }
  }
}
