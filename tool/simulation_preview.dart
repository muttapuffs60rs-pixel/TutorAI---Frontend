// Local, unauthenticated preview of the simulator entry screen.
// flutter run -d web-server -t tool/simulation_preview.dart --web-port 8766
import 'package:flutter/material.dart';
import 'package:tutor_preethi/screens/simulations_screen.dart';

void main() => runApp(const MaterialApp(home: SimulationsScreen()));
