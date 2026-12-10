import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Solo las tarjetas de tareas: el interruptor «Solo pendientes» también es
/// un ListTile y no debe contarse como tarea.
final Finder taskTiles = find.descendant(
  of: find.byType(Card),
  matching: find.byType(ListTile),
);
