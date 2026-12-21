import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Turns a photo (JPEG / PNG bytes) into the model input: [size]×[size]
/// RGB bytes, center-cropped to a square and rotated upright (EXIF).
/// Returns null when the image cannot be decoded.
///
/// Pure Dart, so it can run in a background isolate (`compute`).
Uint8List? preprocessForModel(Uint8List bytes, {int size = 192}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final upright = img.bakeOrientation(decoded);
  final square = img.copyResizeCropSquare(
    upright,
    size: size,
    interpolation: img.Interpolation.average,
  );
  return square.getBytes(order: img.ChannelOrder.rgb);
}

/// Shrinks a photo so its longer side is at most [maxSide] and encodes it as
/// JPEG (for photos of user products and dishes). Null if not decodable.
Uint8List? shrinkPhoto(Uint8List bytes, {int maxSide = 1024}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  var photo = img.bakeOrientation(decoded);
  if (photo.width > maxSide || photo.height > maxSide) {
    photo = photo.width >= photo.height
        ? img.copyResize(photo, width: maxSide)
        : img.copyResize(photo, height: maxSide);
  }
  return img.encodeJpg(photo, quality: 85);
}
