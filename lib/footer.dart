import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class FooterLinks extends StatelessWidget {
  const FooterLinks({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      alignment: Alignment.center,
      child: Wrap(
        spacing: 30,
        children: [
          _footerButton("About", 'https://www.gobchess.com/about.html',),
          _footerButton("Privacy Policy",'https://www.gobchess.com/privacy.html'),
          _footerButton("Contact Us",'https://www.gobchess.com/contact.html'),
        ],
      ),
    );
  }

  Widget _footerButton(String text, String url) {
    return InkWell(
      onTap: () async {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          decoration: TextDecoration.underline,
          color: Colors.white
        ),
      ),
    );
  }
}
