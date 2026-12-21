import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';

/// Event colours (the Google Calendar set); events store the index.
const eventColors = [
  Color(0xFF039BE5), // peacock (default)
  Color(0xFFD50000), // tomato
  Color(0xFFE67C73), // flamingo
  Color(0xFFF4511E), // tangerine
  Color(0xFFF6BF26), // banana
  Color(0xFF33B679), // sage
  Color(0xFF0B8043), // basil
  Color(0xFF3F51B5), // blueberry
  Color(0xFF7986CB), // lavender
  Color(0xFF8E24AA), // grape
  Color(0xFF616161), // graphite
];

Color eventColor(int index) =>
    eventColors[index >= 0 && index < eventColors.length ? index : 0];

/// Readable text on [background].
Color onEventColor(Color background) =>
    background.computeLuminance() > 0.5 ? Colors.black87 : Colors.white;

String eventColorName(int index) =>
    S.eventColorNames[index >= 0 && index < eventColors.length ? index : 0];
