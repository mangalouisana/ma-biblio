import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/cart_item.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/user.dart';
import 'api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() =>
      statusCode != null ? 'ApiException ($statusCode): $message' : message;
}

class ApiService {
  final http.Client _client;
  String? _authToken;

  ApiService({http.Client? client, String? authToken})
    : _client = client ?? http.Client(),
      _authToken = authToken;

  void setAuthToken(String? token) {
    _authToken = token;
  }

  Map<String, String> _headers({bool requiresAuth = false}) {
    final headers = Map<String, String>.from(ApiConfig.defaultHeaders);
    if (requiresAuth && _authToken != null && _authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  Future<List<Product>> fetchProducts({String? category}) async {
    final query = (category != null && category != 'all')
        ? '?category=${Uri.encodeComponent(category)}'
        : '';
    final uri = Uri.parse('${ApiConfig.baseUrl}/products$query');

    try {
      final response = await _client
          .get(uri, headers: _headers())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> rawList = decoded is List
            ? decoded
            : (decoded['data'] as List<dynamic>? ?? const []);
        return rawList
            .map((item) => Product.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      throw ApiException(
        'Erreur lors du chargement du catalogue.',
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Backend indisponible pour le moment.');
    }
  }

  Future<User> login({required String email, required String password}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/login');
    final response = await _client
        .post(
          uri,
          headers: _headers(),
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = _safeDecodeMap(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final user = User.fromJson(
        decoded['user'] as Map<String, dynamic>? ?? decoded,
      );
      final token = decoded['token']?.toString() ?? user.token;
      if (token != null && token.isNotEmpty) {
        _authToken = token;
      }
      return user;
    }

    throw ApiException(
      decoded['message']?.toString() ?? 'Identifiants invalides.',
      statusCode: response.statusCode,
    );
  }

  Future<User> register({
    required String fullName,
    required String email,
    required String password,
    String? niveau,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/register');
    final response = await _client
        .post(
          uri,
          headers: _headers(),
          body: jsonEncode({
            'full_name': fullName,
            'email': email,
            'password': password,
            if (niveau != null && niveau.isNotEmpty) 'niveau': niveau,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = _safeDecodeMap(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final user = User.fromJson(
        decoded['user'] as Map<String, dynamic>? ?? decoded,
      );
      final token = decoded['token']?.toString() ?? user.token;
      if (token != null && token.isNotEmpty) {
        _authToken = token;
      }
      return user;
    }

    throw ApiException(
      decoded['message']?.toString() ?? 'Inscription impossible.',
      statusCode: response.statusCode,
    );
  }

  Future<Order> createOrder({
    required List<CartItem> items,
    required double totalAmount,
    String? paymentIntentId,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/orders');
    final response = await _client
        .post(
          uri,
          headers: _headers(requiresAuth: true),
          body: jsonEncode({
            'items': items.map((e) => e.toJson()).toList(),
            'total_amount': totalAmount,
            if (paymentIntentId != null) 'payment_intent_id': paymentIntentId,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = _safeDecodeMap(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final orderJson = decoded['order'] as Map<String, dynamic>? ?? decoded;
      return Order.fromJson(orderJson);
    }

    throw ApiException(
      decoded['message']?.toString() ?? 'Création de commande refusée.',
      statusCode: response.statusCode,
    );
  }

  Map<String, dynamic> _safeDecodeMap(String body) {
    if (body.isEmpty) return const {};
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  void dispose() {
    _client.close();
  }
}
