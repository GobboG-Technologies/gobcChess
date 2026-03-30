import 'package:chess_app/web_banner_ad.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'footer.dart';
import 'game_screen.dart';
import 'game_service.dart';
import 'mobile_banner_ad.dart';
import 'dart:ui';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _startGame(BuildContext context, GameService gs, bool vsAI, [int depth = 2]) {
    gs.setupNewGame(vsAI: vsAI, aiDepth: depth);
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const GameScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gs = Provider.of<GameService>(context, listen: false);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 800;

    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      body: Stack(
        children: [
          // Background ambient glows
          Positioned(
            top: -200,
            left: -100,
            child: Container(
              width: 500,
              height: 500,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blueAccent.withOpacity(0.08),
                boxShadow: [
                  BoxShadow(color: Colors.blueAccent.withOpacity(0.08), blurRadius: 100, spreadRadius: 100),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            right: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.deepPurpleAccent.withOpacity(0.06),
                boxShadow: [
                  BoxShadow(color: Colors.deepPurpleAccent.withOpacity(0.06), blurRadius: 100, spreadRadius: 100),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 20, vertical: 40),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isDesktop ? 960 : 500),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ───────────────── HEADER ─────────────────
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 30, vertical: isDesktop ? 50 : 40),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(color: Colors.white.withOpacity(0.06)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.6),
                                blurRadius: 40,
                                offset: const Offset(0, 20),
                              )
                            ],
                          ),
                          child: Column(
                            children: const [
                              Icon(Icons.sports_esports_rounded, size: 64, color: Colors.white),
                              SizedBox(height: 24),
                              Text(
                                "GOB CHESS\nPRO",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 42,
                                  height: 1.1,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 16),
                              Text(
                                "Master your strategy • Challenge the AI",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white60,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        SizedBox(height: isDesktop ? 50 : 36),

                        // ───────────────── GAME MODES ─────────────────
                        if (isDesktop)
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _modeCard(
                                    icon: Icons.people_alt_rounded,
                                    title: "Local Multiplayer",
                                    subtitle: "Play with a friend on the same device",
                                    color: const Color(0xFF10B981),
                                    onTap: () => _startGame(context, gs, false),
                                    isDesktop: true,
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Column(
                                    children: [
                                      _modeCard(
                                        icon: Icons.smart_toy_rounded,
                                        title: "Play vs AI — Easy",
                                        subtitle: "Beginner friendly opponent",
                                        color: const Color(0xFF3B82F6),
                                        onTap: () => _startGame(context, gs, true, 2),
                                        isDesktop: true,
                                      ),
                                      const SizedBox(height: 20),
                                      _modeCard(
                                        icon: Icons.psychology_alt_rounded,
                                        title: "Play vs AI — Hard",
                                        subtitle: "Advanced strategic AI",
                                        color: const Color(0xFFEF4444),
                                        onTap: () => _startGame(context, gs, true, 3),
                                        isDesktop: true,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          _modeCard(
                            icon: Icons.people_alt_rounded,
                            title: "Local Multiplayer",
                            subtitle: "Play with a friend on the same device",
                            color: const Color(0xFF10B981),
                            onTap: () => _startGame(context, gs, false),
                          ),
                          const SizedBox(height: 16),
                          _modeCard(
                            icon: Icons.smart_toy_rounded,
                            title: "Play vs AI — Easy",
                            subtitle: "Beginner friendly opponent",
                            color: const Color(0xFF3B82F6),
                            onTap: () => _startGame(context, gs, true, 2),
                          ),
                          const SizedBox(height: 16),
                          _modeCard(
                            icon: Icons.psychology_alt_rounded,
                            title: "Play vs AI — Hard",
                            subtitle: "Advanced strategic AI",
                            color: const Color(0xFFEF4444),
                            onTap: () => _startGame(context, gs, true, 3),
                          ),
                        ],
                        
                        SizedBox(height: isDesktop ? 60 : 40),

                        /// ADS SECTION
                        Container(
                          alignment: Alignment.center,
                          child: kIsWeb
                              ? const WebAdBanner(adSlot: "9905051423")
                              : const MobileBannerAd(),
                        ),

                        SizedBox(height: isDesktop ? 50 : 36),

                        // ───────────────── FOOTER ─────────────────
                        const Text(
                          "PGN Export • Undo Moves • Minimax AI",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const FooterLinks(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool isDesktop = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF18181B).withOpacity(0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          splashColor: color.withOpacity(0.15),
          highlightColor: color.withOpacity(0.05),
          child: Padding(
            padding: EdgeInsets.all(isDesktop ? 28.0 : 20.0),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isDesktop ? 18 : 14),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(color: color.withOpacity(0.2), width: 1.5),
                  ),
                  child: Icon(icon, color: color, size: isDesktop ? 34 : 28),
                ),
                SizedBox(width: isDesktop ? 24 : 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isDesktop ? 20 : 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: isDesktop ? 14 : 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white.withOpacity(0.15),
                  size: 20,
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
