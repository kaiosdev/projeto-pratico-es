// lib/src/services/api_config.dart
//
// Centraliza a URL base do backend. Se o endereço mudar (ex.: deploy em
// produção), só é necessário alterar aqui — nenhum outro arquivo precisa
// saber disso.
//
// A URL pode ser trocada SEM editar o código, na hora de rodar ou gerar o APK:
//
//   flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000
//   flutter build apk --release --dart-define=API_BASE_URL=http://192.168.0.10:3000
//
// Sem o parâmetro, vale o padrão http://10.0.2.2:3000, que é o endereço que
// o emulador Android usa para acessar o "localhost" da máquina onde o
// backend roda em desenvolvimento.
//   • Emulador Android: não precisa de parâmetro.
//   • Celular físico na mesma rede Wi-Fi: use o IP da máquina do backend,
//     ex.: http://192.168.0.10:3000 (o firewall precisa liberar a porta 3000).
//   • `flutter run -d chrome`: use http://127.0.0.1:3000.
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );
}
