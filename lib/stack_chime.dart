/// Stacking toast notifications for Flutter.
///
/// Put one [StackChime] above your navigator, then call [StackChimeController.show] from anywhere below it with
/// `StackChime.of(context)`, or keep a [StackChimeController] and use it without a context.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, PathMetric, lerpDouble;

// The library reads the themes that ship with Flutter, so it works without another package on every supported version.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoTheme;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show ColorScheme, Theme, ThemeExtension;
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

part 'src/card.dart';
part 'src/chime.dart';
part 'src/controller.dart';
part 'src/host.dart';
part 'src/layout.dart';
part 'src/options.dart';
part 'src/style.dart';
