import 'package:reproductormusica/domain/models/song.dart';

abstract class SongDataSourceImpl {
  Future<List<Song>> getSongsFromDevice();
}
