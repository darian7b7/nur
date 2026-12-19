// A picture of a light on a sky: shared through Android's share sheet, or set as the wallpaper
// (MainActivity, channel nur/share). Nothing leaves the phone unless you choose an app to send it to.
import 'package:flutter/services.dart';

/// Where a wallpaper goes.
enum WallpaperPlace { home, lock, both }

const _channel = MethodChannel('nur/share');

/// Opens the share sheet with [png] and [text] (the light's words and source, for apps that take
/// text). False if it could not open.
Future<bool> shareImage(Uint8List png, String text) async {
  try {
    return await _channel.invokeMethod<bool>('shareImage', {'png': png, 'text': text}) ?? false;
  } on Object {
    return false;
  }
}

/// Sets [png] as the wallpaper of the home screen, the lock screen or both. False if it could not.
Future<bool> setWallpaper(Uint8List png, WallpaperPlace where) async {
  try {
    return await _channel.invokeMethod<bool>('setWallpaper', {'png': png, 'where': where.name}) ?? false;
  } on Object {
    return false;
  }
}
