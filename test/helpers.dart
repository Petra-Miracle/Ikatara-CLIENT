import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/theme.dart';

Widget wrap(Widget child, {bool dark = false}) => ProviderScope(
      child: MaterialApp(
        builder: ikateraAppBuilder,
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        home: Scaffold(body: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(16), child: child))),
      ),
    );
