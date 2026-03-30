import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter/foundation.dart';

class MobileBannerAd extends StatefulWidget {
  const MobileBannerAd({super.key});

  @override
  State<MobileBannerAd> createState() => _MobileBannerAdState();
}

class _MobileBannerAdState extends State<MobileBannerAd> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();

    if (!kIsWeb) {
      _bannerAd = BannerAd(
        adUnitId:
        "ca-app-pub-7995717965629777/5394198682", // YOUR ADMOB BANNER ID
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            setState(() => _isLoaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
          },
        ),
      )..load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return const SizedBox();

    if (_bannerAd == null || !_isLoaded) {
      return const SizedBox();
    }

    return SizedBox(
      height: 60,
      child: AdWidget(ad: _bannerAd!),
    );
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }
}