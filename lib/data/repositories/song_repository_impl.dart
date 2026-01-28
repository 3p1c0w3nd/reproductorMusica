import 'package:reproductormusica/domain/datasources/song_datasource_impl.dart';

import '../../domain/repositories/i_song_repository.dart';
import '../../domain/models/song.dart';
import '../../utils/resources/data_state.dart';

class SongRepositoryImpl implements ISongRepository {
  final SongDataSourceImpl _dataSource;

  // Inyección de dependencias: Le pedimos la fuente de datos al constructor
  SongRepositoryImpl(this._dataSource);

  @override
  Future<DataState<List<Song>>> getAllSongs() async {
    try {
      final songs = await _dataSource.getSongsFromDevice();
      return DataSuccess(songs); // ¡Éxito! Devolvemos los datos envueltos
    } catch (e) {
      return DataFailed(e); // Falló, devolvemos el error
    }
  }

  @override
  Future<DataState<void>> toggleFavorite(String songId) async {
    // Lógica para guardar en base de datos local...
    return const DataSuccess(null);
  }
}
