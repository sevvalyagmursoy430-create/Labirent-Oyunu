import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../models/world_theme_data.dart';
import 'ambient_effects_layer.dart';

/// Dünya arka plan görselini canlılık, derinlik bulanıklığı (`BackdropFilter`),
/// temalı atmosferik vinyet ve 60 FPS çevre efektleriyle birlikte sunar.
class MagicalBackground extends StatelessWidget {
  const MagicalBackground({
    super.key,
    required this.world,
    required this.child,
    this.forGameplay = false,
    this.ambientIntensity = 1.0,
  });

  final WorldThemeData world;
  final Widget child;
  final bool forGameplay;
  final double ambientIntensity;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Yüksek canlılıkta dünya mekan görseli
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 550),
          child: SizedBox.expand(
            key: ValueKey(world.backgroundAsset),
            child: Image.asset(
              world.backgroundAsset,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),

        // 2. Oyun ekranında hafif derinlik bulanıklığı (`BackdropFilter`)
        if (forGameplay)
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 3.8, sigmaY: 3.8),
            child: Container(
              color: world.vignetteColor.withValues(alpha: 0.34),
            ),
          ),

        // 3. Dünya renginde atmosferik ışık ve vinyet katmanı
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.15),
              radius: forGameplay ? 1.08 : 1.15,
              colors: [
                world.primaryColor.withValues(alpha: forGameplay ? 0.14 : 0.08),
                world.vignetteColor.withValues(alpha: forGameplay ? 0.50 : 0.28),
                world.vignetteColor.withValues(alpha: forGameplay ? 0.78 : 0.62),
              ],
              stops: const [0.0, 0.62, 1.0],
            ),
          ),
        ),

        // 4. Alt kısımda okunabilirliği artıran yumuşak masalsı geçiş
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                world.vignetteColor.withValues(alpha: forGameplay ? 0.42 : 0.25),
                Colors.transparent,
                world.vignetteColor.withValues(alpha: forGameplay ? 0.58 : 0.50),
              ],
              stops: const [0.0, 0.35, 1.0],
            ),
          ),
        ),

        // 5. Hareketli 60 FPS çevre efektleri (bulut, ateş böceği, peri, kuzey ışığı)
        AmbientEffectsLayer(
          worldId: world.id,
          intensity: ambientIntensity,
        ),

        // 6. Ön plan içeriği
        child,
      ],
    );
  }
}
