import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/world_theme_data.dart';

/// Oyun ekranı altındaki hibrit dokunmatik kontrol paneli:
/// Akıcı Sanal Joystick veya 4 Yönlü D-Pad + Peri Işığı İpucu + Yeniden Başlat.
class MazeControlPanel extends StatelessWidget {
  const MazeControlPanel({
    super.key,
    required this.world,
    required this.useJoystick,
    required this.hintActive,
    required this.onDirectionChanged,
    required this.onToggleControlMode,
    required this.onHintPressed,
    required this.onRestartPressed,
  });

  final WorldThemeData world;
  final bool useJoystick;
  final bool hintActive;
  final ValueChanged<Offset> onDirectionChanged;
  final VoidCallback onToggleControlMode;
  final VoidCallback onHintPressed;
  final VoidCallback onRestartPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            world.vignetteColor.withValues(alpha: 0.72),
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Sol yardımcı butonlar: Kontrol Modu & Yeniden Başlat
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SideUtilityButton(
                icon: useJoystick
                    ? Icons.gamepad_rounded
                    : Icons.control_camera_rounded,
                label: useJoystick ? 'Yön Tuşu' : 'Joystick',
                accentColor: world.accentColor,
                onTap: onToggleControlMode,
              ),
              const SizedBox(height: 8),
              _SideUtilityButton(
                icon: Icons.refresh_rounded,
                label: 'Tekrarla',
                accentColor: Colors.white70,
                onTap: onRestartPressed,
              ),
            ],
          ),

          // Orta ana kontrol: Sanal Joystick veya D-Pad
          if (useJoystick)
            _VirtualJoystick(
              world: world,
              size: 120,
              onChanged: onDirectionChanged,
            )
          else
            _VirtualDPad(
              world: world,
              onChanged: onDirectionChanged,
            ),

          // Sağ yardımcı buton: Peri Işığı İpucu + İpucu metni
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SideUtilityButton(
                icon: Icons.auto_awesome,
                label: hintActive ? 'Yol Açık' : 'Peri Işığı',
                accentColor: hintActive
                    ? const Color(0xFFFFEA70)
                    : world.diamondGlowColor,
                highlighted: hintActive,
                onTap: onHintPressed,
              ),
              const SizedBox(height: 8),
              Container(
                width: 78,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Text(
                  'Kaydır veya\nDokun',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 9.5,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SideUtilityButton extends StatelessWidget {
  const _SideUtilityButton({
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 78,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: highlighted
                ? accentColor.withValues(alpha: 0.28)
                : Colors.black.withValues(alpha: 0.46),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: highlighted
                  ? accentColor
                  : accentColor.withValues(alpha: 0.55),
              width: highlighted ? 1.8 : 1.2,
            ),
            boxShadow: highlighted
                ? [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.45),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: accentColor, size: 20),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VirtualJoystick extends StatefulWidget {
  const _VirtualJoystick({
    required this.world,
    required this.size,
    required this.onChanged,
  });

  final WorldThemeData world;
  final double size;
  final ValueChanged<Offset> onChanged;

  @override
  State<_VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<_VirtualJoystick> {
  Offset _knob = Offset.zero;

  double get _maxRadius => widget.size * 0.34;

  void _updateFromLocal(Offset localPos) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final delta = localPos - center;
    final dist = delta.distance;
    if (dist < 4.0) {
      setState(() => _knob = Offset.zero);
      widget.onChanged(Offset.zero);
      return;
    }

    final clampedDist = math.min(dist, _maxRadius);
    final dir = delta / dist;
    setState(() => _knob = dir * clampedDist);
    final strength = (clampedDist / _maxRadius).clamp(0.0, 1.0);
    widget.onChanged(dir * strength);
  }

  void _reset() {
    if (_knob != Offset.zero) {
      setState(() => _knob = Offset.zero);
    }
    widget.onChanged(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.world;
    return GestureDetector(
      onPanStart: (d) => _updateFromLocal(d.localPosition),
      onPanUpdate: (d) => _updateFromLocal(d.localPosition),
      onPanEnd: (_) => _reset(),
      onPanCancel: _reset,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Dış büyülü halka
            Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    w.primaryColor.withValues(alpha: 0.28),
                    Colors.black.withValues(alpha: 0.52),
                  ],
                ),
                border: Border.all(
                  color: w.accentColor.withValues(alpha: 0.72),
                  width: 2.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: w.primaryColor.withValues(alpha: 0.35),
                    blurRadius: 14,
                  ),
                ],
              ),
            ),
            // Yön kılavuz okları
            Positioned(
              top: 7,
              child: Icon(
                Icons.keyboard_arrow_up_rounded,
                size: 16,
                color: w.accentColor.withValues(alpha: 0.65),
              ),
            ),
            Positioned(
              bottom: 7,
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: w.accentColor.withValues(alpha: 0.65),
              ),
            ),
            Positioned(
              left: 7,
              child: Icon(
                Icons.keyboard_arrow_left_rounded,
                size: 16,
                color: w.accentColor.withValues(alpha: 0.65),
              ),
            ),
            Positioned(
              right: 7,
              child: Icon(
                Icons.keyboard_arrow_right_rounded,
                size: 16,
                color: w.accentColor.withValues(alpha: 0.65),
              ),
            ),
            // Hareketli kristal topuz
            Transform.translate(
              offset: _knob,
              child: Container(
                width: widget.size * 0.40,
                height: widget.size * 0.40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.3, -0.35),
                    colors: [
                      Colors.white.withValues(alpha: 0.95),
                      w.accentColor,
                      w.primaryColor,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                  border: Border.all(color: Colors.white, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: w.accentColor.withValues(alpha: 0.6),
                      blurRadius: 12,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VirtualDPad extends StatelessWidget {
  const _VirtualDPad({
    required this.world,
    required this.onChanged,
  });

  final WorldThemeData world;
  final ValueChanged<Offset> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 0,
            child: _DPadKey(
              icon: Icons.keyboard_arrow_up_rounded,
              world: world,
              direction: const Offset(0, -1),
              onChanged: onChanged,
            ),
          ),
          Positioned(
            bottom: 0,
            child: _DPadKey(
              icon: Icons.keyboard_arrow_down_rounded,
              world: world,
              direction: const Offset(0, 1),
              onChanged: onChanged,
            ),
          ),
          Positioned(
            left: 2,
            child: _DPadKey(
              icon: Icons.keyboard_arrow_left_rounded,
              world: world,
              direction: const Offset(-1, 0),
              onChanged: onChanged,
            ),
          ),
          Positioned(
            right: 2,
            child: _DPadKey(
              icon: Icons.keyboard_arrow_right_rounded,
              world: world,
              direction: const Offset(1, 0),
              onChanged: onChanged,
            ),
          ),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: world.primaryColor.withValues(alpha: 0.45),
              border: Border.all(
                color: world.accentColor.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DPadKey extends StatefulWidget {
  const _DPadKey({
    required this.icon,
    required this.world,
    required this.direction,
    required this.onChanged,
  });

  final IconData icon;
  final WorldThemeData world;
  final Offset direction;
  final ValueChanged<Offset> onChanged;

  @override
  State<_DPadKey> createState() => _DPadKeyState();
}

class _DPadKeyState extends State<_DPadKey> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
    widget.onChanged(value ? widget.direction : Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        width: 44,
        height: 42,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _pressed
                ? [widget.world.accentColor, widget.world.primaryColor]
                : [
                    widget.world.primaryColor.withValues(alpha: 0.78),
                    widget.world.vignetteColor.withValues(alpha: 0.90),
                  ],
          ),
          border: Border.all(
            color: widget.world.accentColor.withValues(
              alpha: _pressed ? 1.0 : 0.75,
            ),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.world.primaryColor.withValues(
                alpha: _pressed ? 0.65 : 0.25,
              ),
              blurRadius: _pressed ? 12 : 6,
            ),
          ],
        ),
        child: Icon(widget.icon, color: Colors.white, size: 28),
      ),
    );
  }
}
