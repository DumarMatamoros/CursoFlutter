import 'package:flutter/material.dart';

final ThemeData appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
  // Con texto grande los mensajes de validación no caben en una línea:
  // se muestran completos en vez de cortarse con «…».
  inputDecorationTheme: const InputDecorationTheme(errorMaxLines: 3),
);
