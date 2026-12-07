// Konfigurasi alamat backend Django bersama untuk seluruh modul.
// Bisa diganti saat run, mis.:
// flutter run --dart-define=BASE_URL=http://10.0.2.2:8000
const String baseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'https://muhammad-ghazi51-sayang-in.pws.cs.ui.ac.id',
);
