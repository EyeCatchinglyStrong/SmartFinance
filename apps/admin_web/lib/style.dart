import 'package:flutter/material.dart';

const ink = Color(0xff22211e),
    paper = Color(0xfff4f1e9),
    green = Color(0xff167a50),
    teal = Color(0xff087b82),
    red = Color(0xffb53321);
const mono = TextStyle(fontFamily: 'Mono', fontSize: 13);
const title = TextStyle(fontSize: 20, fontWeight: FontWeight.bold);
Widget slip(Widget child, {Color color = paper, double padding = 16}) =>
    Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: ink),
      ),
      child: child,
    );
Widget barcode() => Center(
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      54,
      (i) => Container(
        width: 1 + (i * 7 % 4).toDouble(),
        height: 25,
        margin: const EdgeInsets.only(left: 1.5),
        color: ink,
      ),
    ),
  ),
);
ThemeData receipt() => ThemeData(
  fontFamily: 'Receipt',
  scaffoldBackgroundColor: paper,
  colorScheme: ColorScheme.fromSeed(
    seedColor: teal,
    primary: ink,
    surface: paper,
    error: red,
  ),
  inputDecorationTheme: const InputDecorationTheme(
    border: OutlineInputBorder(borderRadius: BorderRadius.zero),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      shape: const RoundedRectangleBorder(),
      minimumSize: const Size(100, 46),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      shape: const RoundedRectangleBorder(),
      side: const BorderSide(color: ink),
    ),
  ),
);
