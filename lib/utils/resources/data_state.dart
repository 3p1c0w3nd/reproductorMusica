// lib/utils/resources/data_state.dart

// Esta clase es un envoltorio (wrapper) para nuestras respuestas.
// Nos dice si una operación fue exitosa (trae datos) o falló (trae error).
abstract class DataState<T> {
  final T? data;
  final Object?
  error; // Usamos Object para ser agnósticos (puede ser DioError o cualquier otro)

  const DataState({this.data, this.error});
}

class DataSuccess<T> extends DataState<T> {
  const DataSuccess(T data) : super(data: data);
}

class DataFailed<T> extends DataState<T> {
  const DataFailed(Object error) : super(error: error);
}
