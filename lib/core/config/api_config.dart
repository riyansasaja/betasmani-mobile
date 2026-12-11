class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://esamani-baru.pta-manado.go.id',
  );
}
