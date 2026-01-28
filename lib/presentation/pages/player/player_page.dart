import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/player_controller.dart';
import '../../widgets/common/modern_rive_animation.dart';
import 'player_detail_page.dart';
import 'player_fun_page.dart';

class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Inyectamos el controlador
    final controller = Get.put(PlayerController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2C), // Fondo oscuro
      body: SafeArea(
        child: Column(
          children: [
            // HEADER con Animación Rive
            SizedBox(
              height: 250,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const ModernRiveAnimation(
                    asset: 'assets/animation/background_play.riv',
                    fit: BoxFit.cover,
                  ),
                  Positioned.fill(child: Container(color: Colors.black54)),
                  const SizedBox(
                    height: 150,
                    width: 150,
                    child: ModernRiveAnimation(
                      asset: 'assets/animation/play.riv',
                      fit: BoxFit.contain,
                    ),
                  ),
                  Positioned(
                    top: 16,
                    child: Obx(() {
                      final currentSong = controller.currentSong.value;
                      final text = currentSong != null
                          ? '${currentSong.title} • ${currentSong.artist}'
                                .toUpperCase()
                          : 'SELECT A SONG';
                      return Text(
                        text,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                          letterSpacing: 1.5,
                        ),
                      );
                    }),
                  ),
                  Positioned(
                    left: 16,
                    child: CircleAvatar(
                      backgroundColor: Colors.white10,
                      child: const Icon(Icons.favorite, color: Colors.white54),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    child: CircleAvatar(
                      backgroundColor: Colors.white10,
                      child: const Icon(
                        Icons.more_horiz,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // LISTA DE CANCIONES
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: controller.playlist.length,
                  itemBuilder: (context, index) {
                    final song = controller.playlist[index];

                    return Obx(() {
                      final isCurrentSong =
                          controller.currentSong.value?.id == song.id;
                      final isPlaying = controller.isPlaying.value;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isCurrentSong
                              ? const Color(0xFF2C2C3E)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: isCurrentSong
                              ? null
                              : Border.all(color: Colors.white10),
                          boxShadow: isCurrentSong
                              ? [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          title: Text(
                            song.title,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: isCurrentSong
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          subtitle: Text(
                            song.artist,
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                          trailing: InkWell(
                            onTap: () {
                              if (isCurrentSong) {
                                controller.togglePlayPause();
                              } else {
                                controller.playSong(song);
                              }
                            },
                            child: Container(
                              height: 40,
                              width: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isCurrentSong
                                    ? const Color(0xFFFF6B00) // Naranja
                                    : Colors.white10,
                                boxShadow: isCurrentSong
                                    ? [
                                        BoxShadow(
                                          color: const Color(0x66FF6B00),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Icon(
                                isCurrentSong && isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: isCurrentSong
                                    ? Colors.white
                                    : Colors.white54,
                              ),
                            ),
                          ),
                          onTap: () {
                            // Navegar al detalle para ver la animación grande
                            Get.to(() => PlayerDetailPage(song: song));
                          },
                        ),
                      );
                    });
                  },
                );
              }),
            ),
          ],
        ),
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
}
