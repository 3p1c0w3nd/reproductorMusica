import 'package:on_audio_query/on_audio_query.dart'; // Importamos la librería
import 'package:reproductormusica/data/datasources/local/local_database_data_source.dart';
import 'package:reproductormusica/domain/datasources/song_datasource_impl.dart';
import '../../../domain/models/song.dart';

class LocalSongDataSource implements SongDataSourceImpl {
  // 1. Instanciamos la clase de la librería
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final LocalDatabaseDataSource _databaseDataSource = LocalDatabaseDataSource();

  //Leer canciones del dispositivo
  @override
  Future<List<Song>> getSongsFromDevice() async {
    // 2. Comprobamos si tenemos permiso para ver archivos
    bool hasPermission = await _audioQuery.permissionsStatus();
    if (!hasPermission) {
      // Si no tenemos, lo pedimos
      hasPermission = await _audioQuery.permissionsRequest();
    }

    // 3. Si al final no nos dieron permiso, devolvemos lista vacía
    if (!hasPermission) return [];

    // 3.1 Obtenemos las canciones favoritas de la base de datos
    List<String> favorites = await _databaseDataSource.getFavorites();

    // 4. Pedimos las canciones al celular
    List<SongModel> songsFromDevice = await _audioQuery.querySongs(
      sortType: null,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    // 5. CONVERSIÓN (Mapping)
    // La librería nos da 'SongModel', pero nuestra app usa 'Song'.
    // Tenemos que transformar uno en otro.
    // 3. Cruzamos la información (Mapping avanzado)
    return songsFromDevice.map((deviceSong) {
      final String id = deviceSong.id.toString();

      return Song(
        id: id,
        title: deviceSong.title,
        artist: deviceSong.artist ?? 'Unknown Artist',
        url: deviceSong.uri ?? '',
        coverUrl: null,
        // ¡Aquí está la magia! Si el ID está en la lista de favoritos, es true.
        isFavorite: favorites.contains(id),
      );
    }).toList();
  }
}
