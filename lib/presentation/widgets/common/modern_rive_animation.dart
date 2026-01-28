import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

class ModernRiveAnimation extends StatefulWidget {
  final String asset;
  final BoxFit fit;

  const ModernRiveAnimation({
    super.key,
    required this.asset,
    this.fit = BoxFit.contain,
  });

  @override
  State<ModernRiveAnimation> createState() => _ModernRiveAnimationState();
}

class _ModernRiveAnimationState extends State<ModernRiveAnimation> {
  rive.File? _file;
  rive.RiveWidgetController? _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initRive();
  }

  Future<void> _initRive() async {
    try {
      final file = await rive.File.asset(
        widget.asset,
        riveFactory: rive.Factory.rive,
      );
      if (file != null) {
        if (mounted) {
          setState(() {
            _file = file;
            _controller = rive.RiveWidgetController(file);
            _isInitialized = true;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading Rive asset: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _file?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized || _controller == null) {
      return const SizedBox();
    }
    return rive.RiveWidget(controller: _controller!, fit: _getFit(widget.fit));
  }

  rive.Fit _getFit(BoxFit fit) {
    switch (fit) {
      case BoxFit.fill:
        return rive.Fit.fill;
      case BoxFit.contain:
        return rive.Fit.contain;
      case BoxFit.cover:
        return rive.Fit.cover;
      case BoxFit.fitWidth:
        return rive.Fit.fitWidth;
      case BoxFit.fitHeight:
        return rive.Fit.fitHeight;
      case BoxFit.none:
        return rive.Fit.none;
      case BoxFit.scaleDown:
        return rive.Fit.scaleDown;
    }
  }
}
