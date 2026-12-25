class ApiConfig {
  // Base URL de l'API REST Node.js / PostgreSQL
  static const String baseUrl = 'http://localhost:3000/api';

  static const Map<String, String> defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
}
