import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rive/rive.dart' as rive;
import '../../controllers/player_controller.dart';
import '../../widgets/common/modern_rive_animation.dart';

class PlayerFunPage extends StatefulWidget {
  const PlayerFunPage({super.key});

  @override
  State<PlayerFunPage> createState() => _PlayerFunPageState();
}

class _PlayerFunPageState extends State<PlayerFunPage> {
  final PlayerController controller = Get.find<PlayerController>();

  // Toggle Mode: False = Bird/Divertir, True = Cat/Play
  final RxBool isCatMode = false.obs;

  // -- Rive: Bird (Flutter Dance) --
  rive.BooleanInput? _birdDanceInput;
  rive.TriggerInput? _birdLookUpInput;
  rive.RiveWidgetController? _birdController;
  bool _isBirdInit = false;

  // -- Rive: Cat (Dance Button) --
  rive.BooleanInput? _catPressedInput;
  rive.RiveWidgetController? _catController;
  bool _isCatInit = false;

  @override
  void initState() {
    super.initState();
    _initBird();
    _initCat();

    // Bind audio state to BOTH animations
    ever(controller.isPlaying, (bool playing) {
      if (_birdDanceInput != null) {
        _birdDanceInput!.value = playing;
      }
      if (_catPressedInput != null) {
        _catPressedInput!.value = playing;
      }
    });
  }

  // Initialize Bird
  Future<void> _initBird() async {
    try {
      final file = await rive.File.asset(
        'assets/animation/flutter-dance.riv',
        riveFactory: rive.Factory.rive,
      );

      final widgetController = rive.RiveWidgetController(file!);
      final danceInput = widgetController.stateMachine.boolean('dance');
      final lookUpInput = widgetController.stateMachine.trigger('look up');

      if (mounted) {
        setState(() {
          _birdController = widgetController;
          _birdDanceInput = danceInput;
          _birdLookUpInput = lookUpInput;
          _isBirdInit = true;
          // Initial sync
          _birdDanceInput?.value = controller.isPlaying.value;
        });
      }
    } catch (e) {
      debugPrint('Error init bird: $e');
    }
  }

  // Initialize Cat
  Future<void> _initCat() async {
    try {
      final file = await rive.File.asset(
        'assets/animation/dance-button.riv',
        riveFactory: rive.Factory.rive,
      );

      final widgetController = rive.RiveWidgetController(file!);
      // "IsPressed" seems to be the input for the cat animation based on user description
      final pressedInput = widgetController.stateMachine.boolean('IsPressed');

      if (mounted) {
        setState(() {
          _catController = widgetController;
          _catPressedInput = pressedInput;
          _isCatInit = true;
          // Initial sync
          _catPressedInput?.value = controller.isPlaying.value;
        });
      }
    } catch (e) {
      debugPrint('Error init cat: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        centerTitle: true,
        title: Obx(() {
          final song = controller.currentSong.value;
          if (song == null) return const SizedBox();
          return Column(
            children: [
              Text(
                song.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                song.artist,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          );
        }),
      ),
      body: Stack(
        children: [
          // 1. BACKGROUND (Swaps based on Mode)
          Positioned.fill(
            child: Obx(
              () => ModernRiveAnimation(
                key: ValueKey(isCatMode.value), // Force rebuild to swap clean
                asset: isCatMode.value
                    ? 'assets/animation/background_play.riv'
                    : 'assets/animation/background-divertir.riv',
                fit: BoxFit.cover,
              ),
            ),
          ),

          Positioned.fill(child: Container(color: Colors.black12)),

          // 2. MAIN CONTENT (Wrapped in SafeArea to avoid overlap with AppBar/system bars if needed,
          // but we want full height, so we use spacing/padding responsibly)
          Column(
            children: [
              const Spacer(),

              // CENTER CHARACTER (Swaps based on Mode)
              Obx(
                () => SizedBox(
                  height: 400,
                  width: 400,
                  child: isCatMode.value
                      ? (_isCatInit
                            ? rive.RiveWidget(
                                controller: _catController!,
                                fit: rive.Fit.contain,
                              )
                            : const SizedBox())
                      : (_isBirdInit
                            ? rive.RiveWidget(
                                controller: _birdController!,
                                fit: rive.Fit.contain,
                              )
                            : const SizedBox()),
                ),
              ),

              const Spacer(),

              // CONTROLS WINDOW
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.black38,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    // Playback Controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            color: Colors.white,
                            size: 40,
                          ),
                          onPressed: controller.previousSong,
                        ),
                        Obx(
                          () => Container(
                            decoration: const BoxDecoration(
                              color: Colors.white24,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              iconSize: 50,
                              icon: Icon(
                                controller.isPlaying.value
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                              ),
                              onPressed: controller.togglePlayPause,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white,
                            size: 40,
                          ),
                          onPressed: controller.nextSong,
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Slider
                    Obx(
                      () => SliderTheme(
                        data: SliderThemeData(
                          activeTrackColor: Colors.blueAccent,
                          thumbColor: Colors.blueAccent,
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 8,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 16,
                          ),
                        ),
                        child: Slider(
                          value:
                              controller.position.value?.inSeconds.toDouble() ??
                              0,
                          max:
                              controller.duration.value?.inSeconds.toDouble() ??
                              1,
                          onChanged: (val) {
                            // Trigger Bird 'look up' only if in Bird Mode
                            if (!isCatMode.value) {
                              _birdLookUpInput?.fire();
                            }
                            controller.seek(Duration(seconds: val.toInt()));
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 100), // Space for bottom button
            ],
          ),

          // 3. TOGGLE BUTTON (Bottom Right)
          Positioned(
            bottom: 30,
            right: 30,
            child: FloatingActionButton(
              backgroundColor: Colors.white24,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Colors.white30),
              ),
              onPressed: () {
                isCatMode.toggle();
              },
              child: Obx(
                () => Icon(
                  isCatMode.value ? Icons.pets : Icons.music_note,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _birdController?.dispose();
    _catController?.dispose();
    super.dispose();
  }
}
