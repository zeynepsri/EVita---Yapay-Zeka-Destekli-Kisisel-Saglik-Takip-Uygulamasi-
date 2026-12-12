import 'package:flutter/material.dart';

const Color _primary = Color(0xFF6C5CE7);
const Color _secondary = Color(0xFFA29BFE);
const Color _text = Color(0xFF171A33);
const Color _muted = Color(0xFF68708E);
const Color _border = Color(0xFFE7E2FF);

class AuthSuccessPage extends StatelessWidget {
  const AuthSuccessPage({
    super.key,
    required this.title,
    required this.message,
    this.primaryButtonText = 'Tamam',
    this.secondaryButtonText = 'Giriş ekranına dön',
    this.onPrimaryPressed,
    this.onSecondaryPressed,
  });

  final String title;
  final String message;
  final String primaryButtonText;
  final String secondaryButtonText;
  final VoidCallback? onPrimaryPressed;
  final VoidCallback? onSecondaryPressed;


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFAFF),
      body: Stack(
        children: [
          const Positioned.fill(child: _AuthBackground()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    children: [
                      const _BrandHeader(compact: true),
                      const SizedBox(height: 46),
                      Container(
                        width: 154,
                        height: 154,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _secondary.withValues(alpha: 0.32),
                              _primary.withValues(alpha: 0.18),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(46),
                          boxShadow: [
                            BoxShadow(
                              color: _primary.withValues(alpha: 0.16),
                              blurRadius: 34,
                              offset: const Offset(0, 18),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const Icon(
                              Icons.mark_email_read_rounded,
                              size: 76,
                              color: _primary,
                            ),
                            Positioned(
                              right: 24,
                              bottom: 25,
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check_rounded, color: _primary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 34),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _text,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.9,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 18,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 38),
                      _GradientButton(
                        text: primaryButtonText,
                        onPressed: onPrimaryPressed ?? () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(height: 14),
                      _OutlineButton(
                        text: secondaryButtonText,
                        onPressed: onSecondaryPressed ??
                            () => Navigator.of(context).popUntil((route) => route.isFirst),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.info_outline_rounded, color: _primary, size: 20),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'E-posta görünmüyorsa spam klasörünü kontrol et.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: compact ? 58 : 70,
          height: compact ? 58 : 70,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFA29BFE), Color(0xFF6C5CE7)],
            ),
            borderRadius: BorderRadius.circular(compact ? 20 : 24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6C5CE7).withValues(alpha: 0.18),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 34),
        ),
        const SizedBox(width: 14),
        Text(
          'EVita',
          style: TextStyle(
            color: const Color(0xFF171A33),
            fontSize: compact ? 42 : 52,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.2,
          ),
        ),
      ],
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.text, required this.onPressed});
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 62,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFA29BFE), Color(0xFF6C5CE7)]),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6C5CE7).withValues(alpha: 0.22),
              blurRadius: 22,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          ),
          child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({required this.text, required this.onPressed});
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF6C5CE7),
          side: const BorderSide(color: _border, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white.withValues(alpha: 0.68),
        ),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
      ),
    );
  }
}

class _AuthBackground extends StatelessWidget {
  const _AuthBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AuthBackgroundPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _AuthBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFFFF), Color(0xFFFBF8FF), Color(0xFFF7F5FF)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    void blob(Offset c, double r, Color color) {
      canvas.drawCircle(c, r, Paint()..color = color.withValues(alpha: 0.18));
    }

    blob(Offset(size.width * -0.04, size.height * 0.05), size.width * 0.28, const Color(0xFFA29BFE));
    blob(Offset(size.width * 0.90, size.height * 0.94), size.width * 0.30, const Color(0xFFA29BFE));
    blob(Offset(size.width * 0.60, size.height * 1.03), size.width * 0.22, const Color(0xFFEDE7FF));

    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFA29BFE).withValues(alpha: 0.22);
    final path = Path()
      ..moveTo(0, size.height * 0.92)
      ..cubicTo(size.width * 0.26, size.height * 0.87, size.width * 0.36, size.height * 1.02, size.width * 0.62, size.height * 0.94)
      ..cubicTo(size.width * 0.80, size.height * 0.88, size.width * 0.90, size.height * 1.00, size.width, size.height * 0.92);
    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
