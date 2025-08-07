import 'package:http/http.dart' as http;
import 'dart:convert';

void main() async {
  print('🧪 Testing UPI Payment APIs...\n');

  // Test 1: Check UPI Status
  print('1. Testing UPI Status API...');
  try {
    final response = await http.get(
      Uri.parse('https://qr-code-1-rvgf.onrender.com/upi-status'),
    );

    print('Status Code: ${response.statusCode}');
    print('Response: ${response.body}\n');
  } catch (e) {
    print('❌ UPI Status API Error: $e\n');
  }

  // Test 2: Generate Payment
  print('2. Testing Generate Payment API...');
  try {
    final paymentResponse = await http
        .post(
          Uri.parse('https://qr-code-1-rvgf.onrender.com/generate-upi'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'name': 'Test User',
            'amount': '149',
            'planType': 'monthly',
            'phoneNumber': '9462153613',
          }),
        )
        .timeout(const Duration(seconds: 30));

    print('Status Code: ${paymentResponse.statusCode}');
    print('Response: ${paymentResponse.body}\n');
  } catch (e) {
    print('❌ Generate Payment API Error: $e\n');
  }

  // Test 3: Check Subscription Status
  print('3. Testing Subscription Status API...');
  try {
    final response = await http.get(
      Uri.parse(
          'https://qr-code-1-rvgf.onrender.com/subscription-status/9462153613'),
    );

    print('Status Code: ${response.statusCode}');
    print('Response: ${response.body}\n');
  } catch (e) {
    print('❌ Subscription Status API Error: $e\n');
  }

  print('✅ API Testing completed!');
}
