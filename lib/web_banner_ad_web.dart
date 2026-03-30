import 'dart:ui_web' as ui;
import 'dart:html' as html;
import 'package:flutter/material.dart';

class WebAdBanner extends StatelessWidget {
  final String adSlot;
  const WebAdBanner({super.key, required this.adSlot});

  @override
  Widget build(BuildContext context) {
    // ignore: undefined_prefixed_name
    ui.platformViewRegistry.registerViewFactory(
      adSlot,
      (int viewId) {
        final iframe = html.IFrameElement()
          ..width = '100%'
          ..height = '100'
          ..style.border = 'none'
          ..srcdoc = '''
        <html>
          <head>
            <script async
              src="https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-7995717965629777"
              crossorigin="anonymous"></script>
          </head>
          <body>
            <ins class="adsbygoogle"
              style="display:block"
              data-ad-client="ca-pub-7995717965629777"
              data-ad-slot="9905051423"
              data-ad-format="auto"
              data-full-width-responsive="true"></ins>
            <script>
              (adsbygoogle = window.adsbygoogle || []).push({});
            </script>
          </body>
        </html>
      ''';
        return iframe;
      },
    );

    return SizedBox(
      height: 100,
      child: HtmlElementView(viewType: adSlot),
    );
  }
}
