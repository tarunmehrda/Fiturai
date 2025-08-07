import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch $url')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('About Fiturai'),
        backgroundColor: const Color(0xFF84C840),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // App Icon
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFF84C840),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.restaurant_menu,
                  color: Colors.white, size: 48),
            ),
            const SizedBox(height: 24),
            // App Name
            RichText(
              text: const TextSpan(
                style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Roboto'),
                children: [
                  TextSpan(
                      text: 'Fitu', style: TextStyle(color: Color(0xFF2E7D32))),
                  TextSpan(
                      text: 'rai', style: TextStyle(color: Color(0xFF4CAF50))),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Tagline
            const Text(
              'Complete Nutrition Tracking',
              style: TextStyle(
                  fontSize: 18,
                  color: Color(0xFF4A7C23),
                  fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            // Instagram
            InkWell(
              onTap: () => _launchUrl('https://instagram.com/fitur.ai'),
              borderRadius: BorderRadius.circular(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.camera_alt, color: Color(0xFF84C840)),
                  SizedBox(width: 8),
                  Text('fiturai (@fitur.ai) • Instagram photos and videos',
                      style: TextStyle(
                          color: Color(0xFF4A7C23),
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Email
            InkWell(
              onTap: () => _launchUrl('mailto:fituraiofficial.com'),
              borderRadius: BorderRadius.circular(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.email, color: Color(0xFF84C840)),
                  SizedBox(width: 8),
                  Text('fituraiofficial.com',
                      style: TextStyle(
                          color: Color(0xFF4A7C23),
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Description
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Text(
                'Fiturai is an app that calculates protein, carbs, fat, and calories for your meals. It features an integrated AI chatbot for nutrition advice, a meal tracker, and a streak system to help you stay consistent. Enjoy a seamless, modern experience with beautiful animations and a focus on your health journey!',
                style: TextStyle(
                    fontSize: 16, color: Color(0xFF1F2937), height: 1.5),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
