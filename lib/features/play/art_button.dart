import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/assets.dart';
import '../../core/palette.dart';

/// A button drawn from the asset pack with its lettering added in the app.
class ArtButton extends StatelessWidget {
  const ArtButton({
    super.key,
    required this.art,
    required this.size,
    required this.labelInsets,
    required this.label,
    required this.labelColor,
    required this.onTap,
  });

  final String art;
  final Size size;
  final EdgeInsets labelInsets;
  final String label;
  final Color labelColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: SizedBox.fromSize(
      size: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(uiSvg(art), fit: BoxFit.fill),
          Padding(
            padding: labelInsets,
            child: FittedBox(
              child: Text(
                label,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 24,
                  fontVariations: fontWeightAxis(700),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Round button with a house: leaves the round and goes back to the menu.
/// It has to be held for [holdTime] while a ring fills, so a stray tap does
/// not end the round.
class HomeButton extends StatefulWidget {
  const HomeButton({super.key, required this.onTap, this.size = 46});

  static const holdTime = Duration(milliseconds: 900);

  final VoidCallback onTap;
  final double size;

  @override
  State<HomeButton> createState() => _HomeButtonState();
}

class _HomeButtonState extends State<HomeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold;

  @override
  void initState() {
    super.initState();
    _hold = AnimationController(vsync: this, duration: HomeButton.holdTime)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onTap();
      });
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  void _release() {
    if (!_hold.isCompleted) _hold.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Semantics(
      button: true,
      label: 'Home, press and hold',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _hold.forward(),
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: AnimatedBuilder(
          animation: _hold,
          builder: (context, child) => SizedBox(
            width: size,
            height: size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Transform.scale(scale: 1 + _hold.value * 0.12, child: child),
                if (_hold.value > 0)
                  CircularProgressIndicator(
                    value: _hold.value,
                    strokeWidth: size * 0.09,
                    color: sparkleColor,
                  ),
              ],
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: tealColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: size * 0.07),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x331D2433),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              Icons.home_rounded,
              color: Colors.white,
              size: size * 0.58,
            ),
          ),
        ),
      ),
    );
  }
}
