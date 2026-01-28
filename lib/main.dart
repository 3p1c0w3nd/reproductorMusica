import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:reproductormusica/config/injection/initial_binding.dart';
import 'package:reproductormusica/presentation/pages/player/player_page.dart';
import 'package:rive/rive.dart' as rive;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await rive.RiveNative.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      initialBinding: InitialBinding(),
      title: 'Reproductor de Música',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: PlayerPage(),
    );
  }
}
