import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class EmailService {
  static const String _serviceId = 'service_p615kbb'; // Your Email Service ID
  static const String _templateId = 'template_ie8jpss'; // Your Template ID[cite: 6]
  static const String _publicKey = '1593noKk8xHBoPjIZ'; // Your Public Key
  static const String _privateKey = '7kXLpycax3vEhLHMtWv8E'; // <-- PASTE YOUR PRIVATE KEY HERE

  static Future<bool> sendClientOnboardingEmail({
    required String clientName,
    required String clientEmail,
    required String defaultPassword,
    required String projectName,
    required String jobCode,
    required String siteAddress,
  }) async {
    final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _publicKey,
          'accessToken': _privateKey, // <-- Pass Private Key here
          'template_params': {
            'to_name': clientName,
            'to_email': clientEmail,
            'default_password': defaultPassword,
            'project_name': projectName,
            'job_code': jobCode,
            'site_address': siteAddress,
          },
        }),
      );

      debugPrint('====================================');
      debugPrint('[EmailJS Status]: ${response.statusCode}');
      debugPrint('[EmailJS Response]: ${response.body}');
      debugPrint('====================================');

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[EmailJS Error]: $e');
      return false;
    }
  }
}