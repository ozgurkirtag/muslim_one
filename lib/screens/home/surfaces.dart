import 'dart:typed_data';
import '../calendar/reminders.dart';

/// Platform boundary for Android and future WidgetKit / UIActivityViewController.
abstract interface class HomeSurfaces {
  Future<void> refresh();
  Future<bool> hasPrayer();
  Future<void> publishTimes(String json);
  Future<bool> share(Uint8List png, String caption);
}

class NativeSurfaces implements HomeSurfaces {
  const NativeSurfaces();
  @override
  Future<void> refresh() => bridge.invokeMethod<void>('counter');
  @override
  Future<bool> hasPrayer() async =>
      await bridge.invokeMethod<bool>('hasPrayer') ?? false;
  @override
  Future<void> publishTimes(String json) =>
      bridge.invokeMethod<void>('prayers', json);
  @override
  Future<bool> share(Uint8List png, String caption) async =>
      await bridge.invokeMethod<bool>('card', {'png': png, 'text': caption}) ??
      false;
}

const HomeSurfaces surfaces = NativeSurfaces();
