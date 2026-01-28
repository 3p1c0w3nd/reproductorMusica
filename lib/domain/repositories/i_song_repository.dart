import '../../utils/resources/data_state.dart';
import '../models/song.dart';

// La 'I' significa Interface (Contrato)
abstract class ISongRepository {
  // Oye, necesito una forma de buscar todas las canciones
  Future<DataState<List<Song>>> getAllSongs();

  // Y una forma de guardar una como favorita
  Future<DataState<void>> toggleFavorite(String songId);
}
