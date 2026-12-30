import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import '../constants/app_colors.dart';
import 'api_config.dart';

class PaymentException implements Exception {
  final String message;

  const PaymentException(this.message);

  @override
  String toString() => message;
}

class PaymentService {
  final http.Client _client;

  PaymentService({http.Client? client}) : _client = client ?? http.Client();

  /// À appeler une fois dans `main()` avant `runApp` avec la clé publique Stripe.
  static Future<void> initialize({required String publishableKey}) async {
    Stripe.publishableKey = publishableKey;
    await Stripe.instance.applySettings();
  }

  /// Demande au backend Node.js de créer un PaymentIntent Stripe
  /// et retourne le `client_secret` + l'identifiant `payment_intent_id`.
  Future> createPaymentIntent({
    required double amountTnd,
    String currency = 'usd',
    String? authToken,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/payments/create-intent');
    final headers = Map<String, String>.from(ApiConfig.defaultHeaders);
    if (authToken != null && authToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $authToken';
    }

    // Conversion en plus petite unité monétaire (centimes)
    final int amountInCents = (amountTnd * 100).round();

    final response = await _client
        .post(
          uri,
          headers: headers,
          body: jsonEncode({
            'amount': amountInCents,
            'currency': currency,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final Map<String, dynamic> data =
        response.body.isNotEmpty ? jsonDecode(response.body) : {};

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final clientSecret = data['clientSecret']?.toString() ?? '';
      final paymentIntentId = data['paymentIntentId']?.toString() ?? '';
      if (clientSecret.isEmpty) {
        throw const PaymentException('Réponse Stripe invalide (clientSecret manquant).');
      }
      return {
        'clientSecret': clientSecret,
        'paymentIntentId': paymentIntentId,
      };
    }

    throw PaymentException(
      data['message']?.toString() ?? 'Impossible d’initialiser le paiement.',
    );
  }

  /// Initialise et affiche le PaymentSheet Stripe aux couleurs de Papyrus Pro.
  Future<String> processPayment({
    required double amountTnd,
    String? authToken,
    String merchantDisplayName = 'Papyrus Pro',
  }) async {
    final intent = await createPaymentIntent(
      amountTnd: amountTnd,
      authToken: authToken,
    );

    final clientSecret = intent['clientSecret']!;
    final paymentIntentId = intent['paymentIntentId']!;

    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters: SetupPaymentSheetParameters(
        paymentIntentClientSecret: clientSecret,
        merchantDisplayName: merchantDisplayName,
        style: ThemeMode.light,
        appearance: const PaymentSheetAppearance(
          colors: PaymentSheetAppearanceColors(
            primary: AppColors.moka,
            background: AppColors.parchemin,
            componentBackground: Colors.white,
            primaryText: AppColors.darkMoka,
            secondaryText: AppColors.moka,
          ),
        ),
      ),
    );

    await Stripe.instance.presentPaymentSheet();
    return paymentIntentId;
  }

  void dispose() {
    _client.close();
  }
}