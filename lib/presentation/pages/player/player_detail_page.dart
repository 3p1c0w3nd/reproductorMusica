import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../domain/models/song.dart';
import '../../controllers/player_controller.dart';
import '../../widgets/common/modern_rive_animation.dart';
import 'player_fun_page.dart';

class PlayerDetailPage extends StatefulWidget {
  final Song song;
  const PlayerDetailPage({super.key, required this.song});

  @override
  State<PlayerDetailPage> createState() => _PlayerDetailPageState();
}

class _PlayerDetailPageState extends State<PlayerDetailPage> {
  late PlayerController controller;
  // La canción que se muestra en pantalla (puede ser estática o dinámica)
  late Rx<Song> displayedSong;
  // Flag para saber si estamos "sincronizados" con el reproductor
  bool _isSynced = false;

  @override
  void initState() {
    super.initState();
    controller = Get.find<PlayerController>();
    displayedSong = widget.song.obs;

    // Check inicial: Si la canción que suena es la misma que abrimos, nos sincronizamos
    final current = controller.currentSong.value;
    if (current != null && current.id == widget.song.id) {
      _isSynced = true;
      displayedSong.value = current;
    }

    // Escuchamos cambios en la canción actual
    ever(controller.currentSong, (Song? newSong) {
      if (newSong == null) return;

      // Si el reproductor cambia a la canción que estamos viendo (o su ID),
      // nos enganchamos (Sync = true)
      if (newSong.id == displayedSong.value.id) {
        _isSynced = true;
      }

      // Si estamos sincronizados, la pantalla debe actualizarse con la nueva canción
      if (_isSynced) {
        displayedSong.value = newSong;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'PLAYING NOW',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. FONDO ANIMADO
          const Positioned.fill(
            child: ModernRiveAnimation(
              asset: 'assets/animation/background_play.riv',
              fit: BoxFit.cover,
            ),
          ),

          // Filtro oscuro
          Positioned.fill(child: Container(color: Colors.black38)),

          // 2. CONTENIDO PRINCIPAL
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),

                // 3. ANIMACIÓN CENTRAL
                const SizedBox(
                  height: 300,
                  width: 300,
                  child: ModernRiveAnimation(
                    asset: 'assets/animation/play.riv',
                    fit: BoxFit.contain,
                  ),
                ),

                const Spacer(),

                // 4. INFORMACIÓN DE LA CANCIÓN
                Obx(() {
                  final current = displayedSong.value;
                  return Column(
                    children: [
                      Text(
                        current.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        current.artist,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  );
                }),

                const SizedBox(height: 32),

                // 5. BARRA DE PROGRESO
                // La barra sigue escuchando al controlador global
                Obx(
                  () => Column(
                    children: [
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 2,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 14,
                          ),
                          activeTrackColor: Colors.orangeAccent,
                          inactiveTrackColor: Colors.white24,
                          thumbColor: Colors.orangeAccent,
                        ),
                        child: Slider(
                          value:
                              controller.position.value?.inSeconds
                                  .toDouble()
                                  .clamp(
                                    0.0,
                                    controller.duration.value?.inSeconds
                                            .toDouble() ??
                                        0.0,
                                  ) ??
                              0.0,
                          max:
                              controller.duration.value?.inSeconds.toDouble() ??
                              1.0,
                          onChanged: (value) {
                            controller.seek(Duration(seconds: value.toInt()));
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatDuration(
                                controller.position.value ?? Duration.zero,
                              ),
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              _formatDuration(
                                controller.duration.value ?? Duration.zero,
                              ),
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 6. CONTROLES DE REPRODUCCIÓN
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildControlButton(
                      icon: Icons.skip_previous_rounded,
                      onTap: controller.previousSong,
                    ),

                    // Botón Play/Pause Inteligente
                    Obx(() {
                      final isPlayingForReal = controller.isPlaying.value;
                      final isSameSong =
                          controller.currentSong.value?.id ==
                          displayedSong.value.id;

                      final showPause = isSameSong && isPlayingForReal;

                      return Container(
                        height: 80,
                        width: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white10,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: IconButton(
                          iconSize: 40,
                          icon: Icon(
                            showPause
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                          ),
                          onPressed: () {
                            if (isSameSong) {
                              controller.togglePlayPause();
                            } else {
                              // Si estamos viendo una canción distinta a la que suena,
                              // al dar Play, empezamos a reproducir ESTA canción.
                              controller.playSong(displayedSong.value);
                              // La lógica en init/ever se encargará de poner _isSynced = true
                            }
                          },
                        ),
                      );
                    }),

                    _buildControlButton(
                      icon: Icons.skip_next_rounded,
                      onTap: controller.nextSong,
                    ),
                  ],
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFFF6B00),
        child: const Icon(Icons.celebration_rounded, color: Colors.white),
        onPressed: () {
          Get.to(() => const PlayerFunPage());
        },
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 60,
      width: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0x0DFFFFFF),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 30),
        onPressed: onTap,
      ),
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(1, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
