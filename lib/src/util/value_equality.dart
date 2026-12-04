import 'package:equatable/equatable.dart';

// Equatable became usable as a mixin in 2.1. Keep the same mixin type for
// editor models while the package also supports Equatable 2.0.x.
// ignore: deprecated_member_use
typedef ValueEquality = EquatableMixin;
