import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'awto_inspect_controller.dart';
import 'awto_inspect_registry.dart';

class AwtoScreenshotExportResult {
  final String directory;
  final String screenshotPath;
  final String uiJsonPath;
  final String aiTxtPath;

  const AwtoScreenshotExportResult({
    required this.directory,
    required this.screenshotPath,
    required this.uiJsonPath,
    required this.aiTxtPath,
  });
}

class AwtoScreenshotExport {
  static Future<AwtoScreenshotExportResult> exportAll({
    required GlobalKey repaintKey,
    required AwtoInspectController controller,
    String? screenName,
    String? outputDir,
  }) async {
    assert(!kIsWeb, 'AwtoScreenshotExport is desktop-only');

    final dir = outputDir ?? Directory.current.path;
    final dirObj = Directory(dir);
    if (!dirObj.existsSync()) {
      dirObj.createSync(recursive: true);
    }

    final screenshotFile = await _captureScreenshot(repaintKey, dir);

    final size = _getRepaintBoundarySize(repaintKey);
    final dpr = _getDevicePixelRatio();
    final uiJson = _buildUiJson(controller, screenName, size, dpr);

    final uiJsonPath = '$dir/screenshot.ui.json';
    await File(uiJsonPath).writeAsString(jsonEncode(uiJson));

    final aiTxt = _buildAiTxt(uiJson);
    final aiTxtPath = '$dir/screenshot.ai.txt';
    await File(aiTxtPath).writeAsString(aiTxt);

    return AwtoScreenshotExportResult(
      directory: dir,
      screenshotPath: screenshotFile.path,
      uiJsonPath: uiJsonPath,
      aiTxtPath: aiTxtPath,
    );
  }

  static Future<File> _captureScreenshot(GlobalKey key, String dir) async {
    final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) throw StateError('RepaintBoundary not found');

    final dpr = _getDevicePixelRatio();
    final image = await boundary.toImage(pixelRatio: dpr);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) throw StateError('Failed to encode image to PNG');

    final bytes = byteData.buffer.asUint8List();
    final path = '$dir/screenshot.png';
    final file = File(path);
    await file.writeAsBytes(bytes);
    return file;
  }

  static ui.Size _getRepaintBoundarySize(GlobalKey key) {
    final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return const ui.Size(800, 600);
    return boundary.size;
  }

  static double _getDevicePixelRatio() {
    return ui.PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1.0;
  }

  static Map<String, dynamic> _buildUiJson(
    AwtoInspectController controller,
    String? screenName,
    ui.Size windowSize,
    double devicePixelRatio,
  ) {
    final registry = AwtoInspectRegistry();
    final allObjects = registry.getAllObjects();
    final recentCommands = controller.recorder.records
        .map((r) => r.toJson())
        .toList();

    return {
      'schema_version': '1.0',
      'generated_at': DateTime.now().toIso8601String(),
      if (screenName != null) 'screen': screenName,
      'window': {
        'width': windowSize.width.toInt(),
        'height': windowSize.height.toInt(),
        'device_pixel_ratio': devicePixelRatio,
      },
      'grid': {
        'enabled': controller.gridEnabled,
        'size': controller.gridSize,
        'alpha': controller.gridAlpha,
      },
      'overlays': {
        'hitboxes': controller.hitboxesEnabled,
        'crosshair': controller.crosshairEnabled,
        'status_line': controller.statusLineEnabled,
      },
      'pointer': controller.currentPointerPosition == null
          ? null
          : {
              'x': controller.currentPointerPosition!.dx,
              'y': controller.currentPointerPosition!.dy,
            },
      'hovered_object': controller.hoveredObject?.toJson(),
      'selected_object': controller.selectedObject?.toJson(),
      'visible_objects': allObjects.map((o) => o.toJson()).toList(),
      'object_count': allObjects.length,
      'recording_active': controller.recordingEnabled,
      'recent_commands': recentCommands,
    };
  }

  static String _buildAiTxt(Map<String, dynamic> uiJson) {
    final buf = StringBuffer();

    buf.writeln('AWTO GUI Inspect — Screen Snapshot');
    buf.writeln('===================================');
    buf.writeln();

    final generated = uiJson['generated_at'] as String?;
    buf.writeln('Generated:  ${generated ?? "unknown"}');

    final screen = uiJson['screen'] as String? ?? '(unnamed)';
    buf.writeln('Screen:     $screen');

    final window = uiJson['window'] as Map<String, dynamic>?;
    if (window != null) {
      final w = window['width'];
      final h = window['height'];
      final dpr = window['device_pixel_ratio'];
      buf.writeln('Window:     ${w}x${h}px  (dpr: $dpr)');
    }

    buf.writeln();

    final grid = uiJson['grid'] as Map<String, dynamic>?;
    if (grid != null) {
      final size = grid['size'];
      final alpha = grid['alpha'];
      final enabled = grid['enabled'] as bool? ?? false;
      buf.writeln('Grid:       ${size}px, alpha=${alpha}  [${enabled ? 'enabled' : 'disabled'}]');
    }

    final pointer = uiJson['pointer'] as Map<String, dynamic>?;
    if (pointer != null) {
      final x = pointer['x'];
      final y = pointer['y'];
      buf.writeln('Pointer:    $x, $y');
    } else {
      buf.writeln('Pointer:    not tracked');
    }

    final hoveredObj = uiJson['hovered_object'] as Map<String, dynamic>?;
    if (hoveredObj != null) {
      final id = hoveredObj['ui_id'] as String?;
      final type = hoveredObj['type'] as String?;
      buf.writeln('Hovered:    $id ($type)');
    } else {
      buf.writeln('Hovered:    none');
    }

    final selectedObj = uiJson['selected_object'] as Map<String, dynamic>?;
    if (selectedObj != null) {
      final id = selectedObj['ui_id'] as String?;
      final type = selectedObj['type'] as String?;
      buf.writeln('Selected:   $id ($type)');
    } else {
      buf.writeln('Selected:   none');
    }

    buf.writeln();

    final objectCount = uiJson['object_count'] as int? ?? 0;
    buf.writeln('Visible UI Objects ($objectCount):');

    final visibleObjects = uiJson['visible_objects'] as List? ?? [];
    for (final obj in visibleObjects) {
      if (obj is Map<String, dynamic>) {
        final id = obj['ui_id'] as String? ?? '?';
        final type = obj['type'] as String? ?? '?';
        final label = obj['label'] as String? ?? '';
        final bounds = obj['bounds'] as Map<String, dynamic>?;
        final safety = obj['safety_class'] as String? ?? '-';

        if (bounds != null) {
          final x = bounds['x'];
          final y = bounds['y'];
          final w = bounds['w'];
          final h = bounds['h'];
          buf.writeln('  $id  [$type]  $label  @ ($x,$y) ${w}x${h}  safety=$safety');
        } else {
          buf.writeln('  $id  [$type]  $label  safety=$safety');
        }
      }
    }

    buf.writeln();

    final commands = uiJson['recent_commands'] as List? ?? [];
    buf.writeln('Recent Commands (${commands.length}):');
    for (final cmd in commands) {
      if (cmd is Map<String, dynamic>) {
        final ts = cmd['timestamp'] as String? ?? '?';
        final wid = cmd['widget_id'] as String? ?? '?';
        final command = cmd['command'] as Map<String, dynamic>?;
        final cmdStr = (command?['command'] as String?) ?? '?';
        buf.writeln('  $ts  $wid  $cmdStr');
      }
    }

    return buf.toString();
  }
}
