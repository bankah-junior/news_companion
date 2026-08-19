// Run with: dart run tool/generate_icon.dart
// Generates assets/icons/app_icon.png (1024x1024)
// Requires: image package  →  dart pub add image

import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  const size = 1024;
  final image = img.Image(width: size, height: size);

  // Background — dark navy #0A0E1A
  img.fill(image, color: img.ColorRgb8(10, 14, 26));

  // Outer circle — deep blue #1565C0
  img.fillCircle(image,
      x: size ~/ 2, y: size ~/ 2, radius: 440,
      color: img.ColorRgb8(21, 101, 192));

  // Inner circle — slightly lighter
  img.fillCircle(image,
      x: size ~/ 2, y: size ~/ 2, radius: 390,
      color: img.ColorRgb8(25, 118, 210));

  // Candlestick chart — white lines
  final white = img.ColorRgb8(255, 255, 255);
  final green = img.ColorRgb8(76, 175, 80);
  final red   = img.ColorRgb8(244, 67, 54);

  // Draw 3 simplified candlesticks
  final candles = [
    (x: 370, bodyTop: 480, bodyBot: 580, wickTop: 430, wickBot: 620, bull: false),
    (x: 512, bodyTop: 400, bodyBot: 500, wickTop: 360, wickBot: 540, bull: true),
    (x: 654, bodyTop: 350, bodyBot: 450, wickTop: 310, wickBot: 490, bull: true),
  ];

  for (final c in candles) {
    final color = c.bull ? green : red;
    // Wick
    img.drawLine(image,
        x1: c.x, y1: c.wickTop, x2: c.x, y2: c.wickBot,
        color: white, thickness: 6);
    // Body
    img.fillRect(image,
        x1: c.x - 28, y1: c.bodyTop, x2: c.x + 28, y2: c.bodyBot,
        color: color);
  }

  // Bottom label line
  img.drawLine(image,
      x1: 300, y1: 680, x2: 724, y2: 680,
      color: img.ColorRgb8(180, 180, 180), thickness: 4);

  final outFile = File('assets/icons/app_icon.png');
  outFile.parent.createSync(recursive: true);
  outFile.writeAsBytesSync(img.encodePng(image));
  print('Icon written to ${outFile.path}');
}
