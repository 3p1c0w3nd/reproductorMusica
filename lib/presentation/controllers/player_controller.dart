import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import '../../domain/repositories/i_song_repository.dart';
import '../../domain/models/song.dart';

class PlayerController extends GetxController {
  // Buscamos el repositorio usando Get.find()
  // Ya fue inyectado por el Binding en el Paso 3
  final ISongRepository _repository = Get.find<ISongRepository>();

  // Variables Observables (Rx): Cuando cambian, la pantalla se actualiza sola
  final RxList<Song> playlist = <Song>[].obs;
  final Rx<Song?> currentSong = Rx<Song?>(null);
  final RxBool isPlaying = false.obs;
  final RxBool isLoading = true.obs;
  final player = AudioPlayer().obs;

  final Rx<Duration?> duration = Rx<Duration?>(null);
  final Rx<Duration?> position = Rx<Duration?>(null);

  @override
  void onInit() {
    super.onInit();
    // Escuchar cambios en la posición y duración del reproductor
    player.value.positionStream.listen((p) => position.value = p);
    player.value.durationStream.listen(
      (d) => duration.value = d ?? Duration.zero,
    );

    // Escuchar cuando termina la canción para pasar a la siguiente
    player.value.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        nextSong();
      }
    });
    loadSongs();
  }

  void seek(Duration position) {
    player.value.seek(position);
  }

  void nextSong() {
    if (playlist.isEmpty) return;

    // Si no hay canción actual, reproducir la primera
    if (currentSong.value == null) {
      playSong(playlist[0]);
      return;
    }

    int currentIndex = playlist.indexWhere(
      (s) => s.id == currentSong.value!.id,
    );

    if (currentIndex < playlist.length - 1) {
      playSong(playlist[currentIndex + 1]);
    } else {
      // Loop: volver al principio
      playSong(playlist[0]);
    }
  }

  void previousSong() {
    if (playlist.isEmpty) return;

    // Si no hay canción actual, reproducir la primera
    if (currentSong.value == null) {
      playSong(playlist[0]);
      return;
    }

    int currentIndex = playlist.indexWhere(
      (s) => s.id == currentSong.value!.id,
    );

    if (currentIndex > 0) {
      playSong(playlist[currentIndex - 1]);
    } else {
      // Loop: ir a la última
      playSong(playlist[playlist.length - 1]);
    }
  }

  Future<void> loadSongs() async {
    isLoading.value = true;
    final result = await _repository.getAllSongs();

    if (result.data != null) {
      playlist.assignAll(result.data!);
    }
    isLoading.value = false;
  }

  Future<void> playSong(Song song) async {
    try {
      currentSong.value = song;
      isPlaying.value = true;

      if (song.url.isEmpty) {
        // Manejar error de URL vacía
        return;
      }

      await player.value.setUrl(song.url);
      player.value.play();
    } catch (e) {
      print("Error playing song: $e");
      isPlaying.value = false;
    }
  }

  Future<void> togglePlayPause() async {
    if (playlist.isEmpty) return;

    // Si no hay canción seleccionada, darle Play reproduce la primera
    if (currentSong.value == null) {
      playSong(playlist[0]);
      return;
    }

    isPlaying.value = !isPlaying.value;
    if (isPlaying.value) {
      await player.value.play();
    } else {
      await player.value.pause();
    }
  }
}
