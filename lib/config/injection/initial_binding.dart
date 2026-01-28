import 'package:get/get.dart';
import 'package:reproductormusica/domain/datasources/song_datasource_impl.dart';
import '../../data/datasources/local/local_song_data_source.dart';
import '../../data/repositories/song_repository_impl.dart';
import '../../domain/repositories/i_song_repository.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // 1. Cargamos el DataSource (La Cocina)
    Get.lazyPut<SongDataSourceImpl>(() => LocalSongDataSource());

    // 2. Cargamos el Repositorio (El Menú con acceso a Cocina)
    // Notar cómo usamos Get.find() para buscar el DataSource que acabamos de poner arriba
    Get.lazyPut<ISongRepository>(
      () => SongRepositoryImpl(Get.find<SongDataSourceImpl>()),
    );
  }
}
