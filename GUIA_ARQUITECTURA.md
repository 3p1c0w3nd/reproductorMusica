# 🎵 Construyendo tu Reproductor de Música: Guía de Arquitectura Limpia

¡Hola! Esta guía está diseñada para enseñarte paso a paso cómo crear tu reproductor de música profesional. No solo escribiremos código, sino que entenderemos **por qué** hacemos cada cosa.

Usaremos el **Protocolo Maestro v3.0** (Clean Architecture + GetX), que es como el estándar de calidad para que tu app sea robusta, escalable y profesional.

---

## 🧠 Conceptos Básicos: "Arquitectura Limpia" para No-Expertos

Imagina que tu aplicación es un **Restaurante**.

1.  **Presentation (Presentación):** Son los **Meseros** y la **Decoración**. Es lo que el cliente ve (Pantallas) y con quien interactúa. El mesero toma la orden (botones) pero NO cocina la hamburguesa.
2.  **Domain (Dominio):** Es el **Menú** y las **Reglas del Restaurante**. Dice "Aquí vendemos hamburguesas" (Entidades) y "No se sirve desayuno después de las 11" (Reglas de Negocio). No sabe cómo se cocina ni quién es el cliente, solo sabe *qué* se ofrece.
3.  **Data (Datos):** Es la **Cocina** y la **Despensa**. Aquí es donde realmente suceden las cosas sucias: sacar ingredientes de la nevera (Base de datos local), pedir suministros al proveedor (Internet/API). Al Menú no le importa si el tomate viene del mercado A o B, solo quiere tomate.

### ¿Por qué complicarnos?
Para que si mañana quieres cambiar de proveedor de tomates (cambiar Firebase por Supabase), no tengas que redecorar todo el restaurante ni imprimir menús nuevos. Solo cambias la cocina.

---

## 📂 El Esqueleto: Tu Estructura de Carpetas

Antes de escribir código, prepara estas carpetas en `lib/`. Es obligatorio seguir este orden:

```text
lib/
├── config/         # Configuraciones generales (Temas, Rutas, Inyección de Dependencias)
├── core/           # Cosas que usas en toda la app (Errores, Constantes, Utilidades)
├── domain/         # (EL MENÚ) Modelos puros y Contratos (Interfaces)
├── data/           # (LA COCINA) Implementación real de los datos
└── presentation/   # (LOS MESEROS) Pantallas, Widgets y Controladores (GetX)
```

---

## 🧱 Paso 0: Los Cimientos (Core)
*Antes de construir paredes, necesitamos cemento.*

Para que nuestras capas se comuniquen bien (ej. que el repositorio le diga al controlador "Aquí están los datos" o "Hubo un error"), usamos una clase auxiliar llamada `DataState`.

Crea `lib/utils/resources/data_state.dart`:

```dart
// lib/utils/resources/data_state.dart

// Esta clase es un wrapper. Nos dice si una operación fue exitosa o falló.
abstract class DataState<T> {
  final T? data;
  final Object? error; 

  const DataState({this.data, this.error});
}

class DataSuccess<T> extends DataState<T> {
  const DataSuccess(T data) : super(data: data);
}

class DataFailed<T> extends DataState<T> {
  const DataFailed(Object error) : super(error: error);
}
```

---

## 🚀 Paso 1: El Dominio (Domain)
*La parte más pura. Empezamos aquí porque no depende de nada externo.*

### 1.1. La Entidad (`models/song.dart`)
Primero definimos... ¿Qué es una canción en nuestra app?

**IMPORTANTE:** Antes de crear el archivo, asegúrate de tener las librerías necesarias para generar código. Ejecuta esto en tu terminal:

```bash
dart pub add freezed_annotation
dart pub add -d build_runner freezed json_serializable
```

Ahora sí, crea `lib/domain/models/song.dart`.

```dart
// Usamos 'freezed' para generar código seguro y rápido.
import 'package:freezed_annotation/freezed_annotation.dart';

part 'song.freezed.dart';
part 'song.g.dart';

@freezed
abstract class Song with _$Song {
  const factory Song({
    required String id,
    required String title,
    required String artist,
    required String url, // Dónde está el archivo de audio
    required String? coverUrl, // Portada del álbum (opcional)
    @Default(false) bool isFavorite,
  }) = _Song;

  factory Song.fromJson(Map<String, dynamic> json) => _$SongFromJson(json);
}

```
*Tip: Al principio verás errores rojos. Es normal. Para que desaparezcan y se genere el código, ejecuta en la terminal:*

```bash
dart run build_runner build
```

### 1.2. El Repositorio (`repositories/i_song_repository.dart`)
Aquí definimos el "Contrato". Solo decimos **QUÉ** funciones necesitamos, no **CÓMO** se hacen.
Crea `lib/domain/repositories/i_song_repository.dart`.

```dart
import '../../utils/resources/data_state.dart';
import '../models/song.dart';

// La 'I' significa Interface (Contrato)
abstract class ISongRepository {
  // Oye, necesito una forma de buscar todas las canciones
  Future<DataState<List<Song>>> getAllSongs();
  
  // Y una forma de guardar una como favorita
  Future<DataState<void>> toggleFavorite(String songId);
}
```

---

## 🛠️ Paso 2: Los Datos (Data)
*Ahora sí, vamonos a la cocina a implementar ese contrato.*

### 2.1. Data Source (`datasources/local_song_source.dart`)
Imagina que las canciones están en el teléfono. Necesitamos alguien que sepa leer archivos del celular.


```dart
// lib/data/datasources/local_song_source.dart

import 'package:on_audio_query/on_audio_query.dart'; // Importamos la librería
import '../../domain/models/song.dart';

abstract class SongDataSource {
  Future<List<Song>> getSongsFromDevice();
}

class LocalSongDataSource implements SongDataSource {
  // 1. Instanciamos la clase de la librería
  final OnAudioQuery _audioQuery = OnAudioQuery();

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
    return songsFromDevice.map((deviceSong) {
      return Song(
        id: deviceSong.id.toString(),
        title: deviceSong.title,
        artist: deviceSong.artist ?? 'Unknown Artist',
        url: deviceSong.uri ?? '', // Cuidado: uri puede ser null en algunos casos
        coverUrl: null, // on_audio_query maneja el arte diferente, por lo pronto null
        isFavorite: false,
      );
    }).toList();
  }
}
```


### 2.2. Implementación del Repositorio (`repositories/song_repository_impl.dart`)
Este es el puente. Une el contrato (Domain) con la fuente de datos (Data).

```dart
// lib/data/repositories/song_repository_impl.dart

import '../../domain/repositories/i_song_repository.dart';
import '../../domain/models/song.dart';
import '../../utils/resources/data_state.dart';
import '../datasources/local_song_source.dart';

class SongRepositoryImpl implements ISongRepository {
  final SongDataSource _dataSource;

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
```

---

## 💉 Paso 3: Inyección de Dependencias (Con GetX Binding)
*Conectamos las tuberías.*

En vez de código automático, usaremos un **Binding**. Es una clase donde "cargamos" nuestras herramientas antes de empezar la app.

Crea `lib/config/injection/initial_binding.dart`:

```dart
import 'package:get/get.dart';
import '../../data/datasources/local_song_source.dart';
import '../../data/repositories/song_repository_impl.dart';
import '../../domain/repositories/i_song_repository.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // 1. Cargamos el DataSource (La Cocina)
    Get.lazyPut<SongDataSource>(() => LocalSongDataSource());

    // 2. Cargamos el Repositorio (El Menú con acceso a Cocina)
    // Notar cómo usamos Get.find() para buscar el DataSource que acabamos de poner arriba
    Get.lazyPut<ISongRepository>(() => SongRepositoryImpl(Get.find<SongDataSource>()));
  }
}
```

**¡Importante!** Tienes que conectar esto en tu `main.dart` (o donde inicies GetMaterialApp):

```dart
// en main.dart
GetMaterialApp(
  initialBinding: InitialBinding(), // <--- Agrega esto
  // ... resto de tu configuración
)
```

---

## 🎨 Paso 4: Presentación (Presentation)
*Lo que ve el usuario.*

### 4.1. El Controlador (`controllers/player_controller.dart`)
Usamos **GetX** para manejar el estado. El controlador es el cerebro de la pantalla.

```dart
// lib/presentation/controllers/player_controller.dart

import 'package:get/get.dart';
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

  @override
  void onInit() {
    super.onInit();
    loadSongs();
  }

  Future<void> loadSongs() async {
    isLoading.value = true;
    final result = await _repository.getAllSongs();
    
    if (result.data != null) {
      playlist.assignAll(result.data!);
    }
    isLoading.value = false;
  }

  void playSong(Song song) {
    currentSong.value = song;
    isPlaying.value = true;
    // Aquí iría la lógica real para reproducir audio 
    // usando un paquete como 'just_audio'
  }

  void togglePlayPause() {
    isPlaying.value = !isPlaying.value;
  }
}
```

### 4.2. La Pantalla (`pages/player/player_page.dart`)
Aquí dibujamos la UI y escuchamos al controlador.

```dart
// lib/presentation/pages/player/player_page.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/player_controller.dart';

class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Inyectamos el controlador
    final controller = Get.put(PlayerController());

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Música')),
      body: Obx(() { // Obx hace que este pedacito se redibuje si cambian las variables
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView.builder(
          itemCount: controller.playlist.length,
          itemBuilder: (context, index) {
            final song = controller.playlist[index];
            return ListTile(
              title: Text(song.title),
              subtitle: Text(song.artist),
              trailing: Icon(
                Icons.play_circle_fill,
                // Si es la canción actual y está sonando, mostramos otro color
                color: (controller.currentSong.value?.id == song.id && controller.isPlaying.value)
                    ? Colors.green 
                    : Colors.grey,
              ),
              onTap: () => controller.playSong(song),
            );
          },
        );
      }),
      // Barra de reproducción inferior
      bottomNavigationBar: Obx(() {
        final song = controller.currentSong.value;
        if (song == null) return const SizedBox.shrink();

        return Container(
          height: 80,
          color: Colors.black12,
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(song.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(song.artist),
                ],
              ),
              const Spacer(),
              IconButton(
                icon: Icon(controller.isPlaying.value ? Icons.pause : Icons.play_arrow),
                onPressed: controller.togglePlayPause,
                iconSize: 40,
              )
            ],
          ),
        );
      }),
    );
  }
}
```

---

---

## 💾 Paso 5: Persistencia de Datos (Favoritos con SQLite)
*Guardando tus "platillos favoritos" para que no se le olviden al chef.*

A veces necesitamos guardar cosas que sobrevivan aunque cierres la app (Persistencia). Para datos complejos y relaciones, usamos **SQFlite** (SQLite).

### 5.1. Configuración (`pubspec.yaml`)
Asegúrate de tener estas dependencias (tú ya las agregaste, ¡bien hecho!):

```yaml
dependencies:
  sqflite: ^2.4.2
  path_provider: ^2.1.2 
  rive: ^0.14.1 # Para las animaciones
```

### 6.1. Inicialización en `main.dart`
**¡Muy Importante!** Las versiones nuevas de Rive necesitan inicializarse antes de correr la app.

Ve a tu archivo `lib/main.dart` y asegúrate de tener esto:

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rive/rive.dart'; // Importar Rive
import 'config/injection/initial_binding.dart';
import 'presentation/pages/player/player_page.dart';

void main() async {
  // 1. Aseguramos que los widgets estén listos
  WidgetsFlutterBinding.ensureInitialized();
  
  // 2. Inicializamos el motor de Rive
  await RiveNative.init();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Music Player',
      initialBinding: InitialBinding(),
      home: const PlayerPage(),
    );
  }
}
```

### 6.2. Actualizar Controlador (`controllers/player_controller.dart`)
Necesitamos un "Mayordomo" que abra la conexión y cree las tablas. Este será un **Singleton** (solo existe uno en toda la app).

Crea `lib/data/datasources/local/database_helper.dart`:

```dart
import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'music_player.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Creamos la tabla de favoritos. Solo necesitamos el ID por ahora.
    await db.execute('''
      CREATE TABLE favorites(
        id TEXT PRIMARY KEY
      )
    ''');
  }

  // Funciones Helpers

  Future<void> insertFavorite(String id) async {
    final db = await database;
    await db.insert(
      'favorites',
      {'id': id},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeFavorite(String id) async {
    final db = await database;
    await db.delete(
      'favorites',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<String>> getFavorites() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('favorites');
    return List.generate(maps.length, (i) => maps[i]['id'] as String);
  }
}
```

### 5.3. Actualizando el DataSource (`datasources/local_song_source.dart`)
Ahora nuestra "Cocina" debe consultar dos lugares: los archivos del teléfono Y la base de datos de favoritos.

Actualiza `lib/data/datasources/local_song_source.dart`:

```dart
// ... imports
import 'database_helper.dart'; // Importa tu helper

class LocalSongDataSource implements SongDataSource {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final DatabaseHelper _dbHelper = DatabaseHelper(); // Usamos el helper

  @override
  Future<List<Song>> getSongsFromDevice() async {
    // ... (Permisos y querySongs igual que antes) ...

    // 1. Obtenemos las canciones del dispositivo
    List<SongModel> songsFromDevice = await _audioQuery.querySongs(...);

    // 2. Obtenemos la lista de IDs favoritos de la base de datos
    List<String> favorites = await _dbHelper.getFavorites();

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
```

### 5.4. Actualizando el Repositorio (`repositories/song_repository_impl.dart`)
Implementamos la función `toggleFavorite` que dejamos pendiente.

```dart
// ... imports
import '../datasources/local/database_helper.dart'; // Importa el helper (o inyéctalo mejor)

class SongRepositoryImpl implements ISongRepository {
  final SongDataSource _dataSource;
  final DatabaseHelper _dbHelper = DatabaseHelper(); // Idealmente inyectado, pero por simplicidad aquí

  SongRepositoryImpl(this._dataSource);

  @override
  Future<DataState<List<Song>>> getAllSongs() async {
    // Esto ya funciona gracias al cambio en el DataSource
    return await super.getAllSongs(); // (O tu implementación anterior)
  }

  @override
  Future<DataState<void>> toggleFavorite(String songId) async {
    try {
      // Verificamos si ya es favorita para saber si agregar o quitar?
      // Mmm, mejor recibimos el estado deseado o buscamos.
      // Para hacerlo simple: "Toggle" (Alternar).
      
      final favorites = await _dbHelper.getFavorites();
      if (favorites.contains(songId)) {
        await _dbHelper.removeFavorite(songId);
      } else {
        await _dbHelper.insertFavorite(songId);
      }
      return const DataSuccess(null);
    } catch (e) {
      return DataFailed(e);
    }
  }
}
```

### 5.5. Actualizando el Controlador (`presentation/controllers/player_controller.dart`)
Finalmente, conectamos el botón de "Corazón" en la UI.

```dart
// En PlayerController:

  Future<void> toggleFavorite(Song song) async {
    // 1. Optimistic Update (Actualizamos la UI primero para que se sienta rápido)
    final updatedSong = song.copyWith(isFavorite: !song.isFavorite);
    
    // Actualizamos la lista localmente
    final index = playlist.indexWhere((s) => s.id == song.id);
    if (index != -1) {
      playlist[index] = updatedSong;
    }
    // Si es la canción actual, también la actualizamos
    if (currentSong.value?.id == song.id) {
      currentSong.value = updatedSong;
    }

    // 2. Llamamos al repositorio (Backend/DB)
    final result = await _repository.toggleFavorite(song.id);
    
    // 3. Si falla, revertimos el cambio (Rollback)
    if (result is DataFailed) {
      // Revertir lógica... y mostrar error
      Get.snackbar('Error', 'No se pudo guardar favorito');
    }
  }
```

¡Y listo! Ahora tu reproductor recuerda qué canciones te gustan.

---

## 🏁 Resumen: Tu Flujo de Trabajo

Cada vez que quieras agregar algo nuevo (ej. "Crear Playlists"), sigue este orden sagrado:

1.  **Domain**: Define tu Entidad (`Playlist`) y tu Repositorio (`IPlaylistRepository`).
2.  **Data**: Crea el DTO y la implementación (`PlaylistRepositoryImpl`).
3.  **Registro**: Ve a `InitialBinding` y agrega el `Get.lazyPut`.
4.  **Presentation**:
    *   Crea o actualiza el **Controller** (`PlaylistController`).
    *   Diseña la **UI** que escucha al Controller.

¡Y listo! Tienes una aplicación modular, limpia y profesional. Si algo falla en la base de datos, tu UI ni se entera. Si cambias el diseño, tus datos siguen igual. Esa es la belleza de Clean Architecture.



dart pub add freezed_annotation
dart pub add -d build_runner freezed json_serializable

dart run build_runner build --delete-conflicting-outputs

---


---

## 📽️ Paso 6: Pantalla de Detalle (Con Animaciones Rive)
*Hora del show. Vamos a hacer que se vea increíble.*

Crearemos una pantalla de detalle inmersiva con fondo animado, controles completos y la animación central que pediste.

### 6.2. Actualizar Controlador (`controllers/player_controller.dart`)
Necesitamos controlar el progreso de la canción y los botones de siguiente/anterior.

Agrega esto a tu `PlayerController`:


```dart
// ... variables existentes
  final Rx<Duration> position = Duration.zero.obs;
  final Rx<Duration> duration = Duration.zero.obs;

  @override
  void onInit() {
    super.onInit();
    // Escuchar cambios en la posición y duración del reproductor
    player.value.positionStream.listen((p) => position.value = p);
    player.value.durationStream.listen((d) => duration.value = d ?? Duration.zero);
    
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
    // Lógica simple: buscar el índice actual y sumar 1
    if (currentSong.value == null) return;
    int currentIndex = playlist.indexWhere((s) => s.id == currentSong.value!.id);
    
    if (currentIndex < playlist.length - 1) {
      playSong(playlist[currentIndex + 1]);
    } else {
      // Loop: volver al principio
      playSong(playlist[0]); 
    }
  }

  void previousSong() {
    if (currentSong.value == null) return;
    int currentIndex = playlist.indexWhere((s) => s.id == currentSong.value!.id);
    
    if (currentIndex > 0) {
      playSong(playlist[currentIndex - 1]);
    }
  }
```

### 6.3. La Pantalla de Detalle (`pages/player/player_detail_page.dart`)
Aquí usamos los assets de Rive que mencionaste.

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rive/rive.dart';
import '../../domain/models/song.dart';
import '../../controllers/player_controller.dart';

class PlayerDetailPage extends StatelessWidget {
  final Song song;
  const PlayerDetailPage({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    // Buscamos el controlador existente
    final controller = Get.find<PlayerController>();

    return Scaffold(
      extendBodyBehindAppBar: true, // Para que el fondo cubra todo
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text('PLAYING NOW', style: TextStyle(color: Colors.white70, fontSize: 12)),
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
            child: RiveAnimation.asset(
              'assets/animation/background_play.riv',
              fit: BoxFit.cover,
            ),
          ),
          
          // Filtro oscuro para que se lean las letras
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.3)),
          ),

          // 2. CONTENIDO PRINCIPAL
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                
                // 3. ANIMACIÓN CENTRAL (Disco/Círculo)
                SizedBox(
                  height: 300,
                  width: 300,
                  child: const RiveAnimation.asset(
                    'assets/animation/play.riv',
                    fit: BoxFit.contain,
                  ),
                ),
                
                const Spacer(),

                // 4. INFORMACIÓN DE LA CANCIÓN
                Text(
                  song.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  song.artist,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 32),

                // 5. BARRA DE PROGRESO
                Obx(() => Column(
                  children: [
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                        activeTrackColor: Colors.orangeAccent,
                        inactiveTrackColor: Colors.white24,
                        thumbColor: Colors.orangeAccent,
                      ),
                      child: Slider(
                        value: controller.position.value.inSeconds.toDouble().clamp(
                              0.0,
                              controller.duration.value.inSeconds.toDouble(),
                            ),
                        max: controller.duration.value.inSeconds.toDouble(),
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
                            _formatDuration(controller.position.value),
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                          Text(
                            _formatDuration(controller.duration.value),
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                )),

                const SizedBox(height: 24),

                // 6. CONTROLES DE REPRODUCCIÓN
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Botón Anterior
                    _buildControlButton(
                      icon: Icons.skip_previous_rounded,
                      onTap: controller.previousSong,
                    ),
                    
                    // Botón Play/Pause (Más grande)
                    Obx(() => Container(
                      height: 80,
                      width: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: IconButton(
                        iconSize: 40,
                        icon: Icon(
                          controller.isPlaying.value 
                              ? Icons.pause_rounded 
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                        ),
                        onPressed: controller.togglePlayPause,
                      ),
                    )),

                    // Botón Siguiente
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
    );
  }

  Widget _buildControlButton({required IconData icon, required VoidCallback onTap}) {
    return Container(
      height: 60,
      width: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.05),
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
```

¡Ahora tienes un reproductor digno de competir con Spotify! 🚀

---

## 🔧 Paso 7: Corrección de Rive y Lógica Avanzada
*Adaptándonos a los cambios y peticiones complejas.*

Las versiones nuevas de Rive requieren un manejo especial. Además, implementamos una lógica de "Sincronización Inteligente" para que puedas navegar por la lista mientras escuchas otra canción.

### 7.1. El Widget `ModernRiveAnimation`
Para evitar errores de versión y `RangeError`, creamos un wrapper que inicializa Rive de forma segura usando `File.asset`.

Ubicación: `lib/presentation/widgets/common/modern_rive_animation.dart`

```dart
// (Resumen)
class ModernRiveAnimation extends StatefulWidget {
  // ...
  Future<void> _initRive() async {
    // Usamos riveFactory explícito para evitar problemas de parseo
    final file = await rive.File.asset(
      widget.asset,
      riveFactory: rive.Factory.rive,
    );
    // ... inicializamos el controlador ...
  }
}
```

### 7.2. Lógica de "Smart Sync" en Detalle
El usuario pidió poder ver la info de una canción **B** mientras escucha una canción **A**, pero que al darle Play a **B**, la pantalla se "conecte" (sincronice) con el reproductor.

Para lograrlo, convertimos `PlayerDetailPage` en un `StatefulWidget` con esta lógica:

1.  **Estado Desconectado (`_isSynced = false`)**:
    *   Muestra la canción que pediste ver (`displayedSong`).
    *   El botón Play funciona como "Iniciar esta canción".

2.  **Estado Conectado (`_isSynced = true`)**:
    *   Si la canción que suena coincide con la que ves, te conectas.
    *   `displayedSong` se actualiza automáticamente cuando el reproductor cambia (Next/Prev).
    *   El botón Play funciona como Pausa/Reanudar.

**Código Clave:**
```dart
ever(controller.currentSong, (Song? newSong) {
  // Si lo que empieza a sonar es lo que estoy viendo, ¡me conecto!
  if (newSong?.id == displayedSong.value.id) {
    _isSynced = true;
  }
  
  // Si estoy conectado, sigo al líder (el reproductor)
  if (_isSynced && newSong != null) {
    displayedSong.value = newSong;
  }
});
```

Esto permite una experiencia de usuario muy fluida y profesional.

---

## 🎮 Paso 8: La Experiencia Divertida (Player Fun Page)
*Porque la música también es diversión y baile.*

Hemos creado una página especial (`PlayerFunPage`) que lleva la interacción al siguiente nivel, con personajes que bailan y reaccionan a tus acciones.

### 8.1. Retos y Soluciones con Rive
En esta pantalla, manejamos animaciones complejas que reaccionan a:
1.  **Si suena música o no** (Boolean Input).
2.  **Si mueves la barra de progreso** (Trigger Input).
3.  **Cambio de "Modo" (Pájaro vs Gato)**.

Para lograr esto con la versión actual de Rive (0.14.x), tuvimos que acceder directamente a la `StateMachine`:

```dart
// Inicialización Manual (ya que findInput a veces falla)
final widgetController = rive.RiveWidgetController(file!);

// Accedemos a los inputs por nombre (tal cual se definieron en el editor de Rive)
final danceInput = widgetController.stateMachine.boolean('dance');
final lookUpInput = widgetController.stateMachine.trigger('look up');

// Sincronización Reactiva
ever(controller.isPlaying, (bool playing) {
  danceInput?.value = playing; // ¡El personaje baila si la música suena!
});
```

### 8.2. Lógica de "Modo Switch"
Implementamos un cambio dinámico de escena completo. No es solo ocultar un widget, es cambiar el contexto:

*   **Modo Pájaro**: Fondo "Divertido" + Personaje Pájaro (Inputs: dance, look up).
*   **Modo Gato**: Fondo "Play" + Personaje Gato (Inputs: IsPressed).

Usamos una variable reactiva `isCatMode` y `Obx` para reconstruir la escena instantáneamente al tocar el botón flotante (FAB).

### 8.3. Robustez en el Controlador
Descubrimos que si el usuario entraba a esta pantalla sin haber seleccionado una canción, los botones no hacían nada.
Mejoramos `PlayerController` para ser "inteligente":

```dart
Future<void> togglePlayPause() async {
  // Si no hay canción seleccionada (currentSong es null),
  // ¡No te quedes quieto! Reproduce la primera de la lista.
  if (currentSong.value == null && playlist.isNotEmpty) {
    playSong(playlist[0]); 
    return;
  }
  // ... lógica normal ...
}
```

Esto garantiza que la app siempre responda, sin importar dónde empiece el usuario.
