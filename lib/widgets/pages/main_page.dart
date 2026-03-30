import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:qr_creator/qr_types.dart';
import 'package:qr_creator/widgets/qr_button.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

class MainPage extends StatefulWidget {
  final ValueChanged<ThemeMode> setThemeMode;

  const MainPage({super.key, required this.setThemeMode});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  QrType qrType = QrType.link;
  String input = "";

  QrImageView? qrView;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: SizedBox(
          width: double.infinity,
          child: SafeArea(
            child: Column(
              mainAxisAlignment: .start,
              crossAxisAlignment: .center,
              children: [
                Stack(
                  alignment: AlignmentGeometry.topCenter,
                  children: [
                    Text(
                      "QR Creator",
                      style: Theme.of(context).textTheme.displayLarge,
                    ),
                    Row(
                      mainAxisSize: .max,
                      mainAxisAlignment: .end,
                      children: [
                        IconButton(
                          icon: Theme.brightnessOf(context) == .dark
                              ? Icon(Icons.wb_sunny_outlined)
                              : Icon(Icons.nightlight_outlined),
                          onPressed: () {
                            bool isDarkMode =
                                Theme.of(context).brightness == Brightness.dark;
                            widget.setThemeMode(
                              isDarkMode ? ThemeMode.light : ThemeMode.dark,
                            );
                            _regenerate(true);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 32),
                SegmentedButton(
                  segments: [
                    ButtonSegment(value: QrType.raw, label: Text("Raw")),
                    ButtonSegment(
                      value: QrType.text,
                      label: Text("Text"),
                      enabled: true,
                    ),
                    ButtonSegment(
                      value: QrType.link,
                      label: Text("Link"),
                      enabled: true,
                    ),
                  ],
                  selected: {qrType},
                  onSelectionChanged: (selection) {
                    setState(() {
                      qrType = selection.first;
                    });
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: "Enter ${qrType.name}...",
                      prefixIcon: Icon(Icons.input),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(100.0),
                        borderSide: BorderSide(
                          color: Colors.blueAccent, // Hervorhebung durch Farbe
                          width: 2.0,
                        ),
                      ),
                      contentPadding: EdgeInsets.all(20),
                    ),
                    keyboardType: switch (qrType) {
                      .link => TextInputType.url,
                      .raw => TextInputType.text,
                      .text => TextInputType.text,
                    },
                    onSubmitted: (value) => _regenerate(false),
                    onChanged: (value) => setState(() {
                      input = value;
                    }),
                  ),
                ),
                SizedBox(height: 16),
                SizedBox(
                  width: 256,
                  height: 64,
                  child: ElevatedButton.icon(
                    icon: Icon(Icons.qr_code, size: 32),
                    onPressed: () => _regenerate(false),
                    label: Text("Generate", textScaler: TextScaler.linear(1.5)),
                    style: ButtonStyle(elevation: WidgetStatePropertyAll(10)),
                    autofocus: true,
                  ),
                ),
                Card(
                  margin: EdgeInsets.all(16),
                  child: Container(
                    alignment: AlignmentGeometry.center,
                    width: double.infinity,
                    padding: EdgeInsets.all(12),
                    constraints: const BoxConstraints(minHeight: 256),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: 384),
                      child: qrView,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: .center,
                  children: [
                    QrButton(
                      onPressed: () => _downloadSvg(),
                      label: "SVG",
                      icon: Icons.download_for_offline,
                      width: 200,
                    ),
                    QrButton(
                      icon: Icons.download,
                      onPressed: () => _downloadPng(),
                      label: "PNG",
                      width: 200,
                    ),
                    QrButton(
                      icon: Icons.share,
                      onPressed: () => _sharePng(),
                      label: "Share",
                      width: 200,
                    ),
                    QrButton(
                      icon: Icons.copy,
                      onPressed: () => _copyPng(),
                      label: "Copy",
                      width: 200,
                    ),
                  ],
                ),
                SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _regenerate(bool reverseColor) {
    bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    if (reverseColor) {
      isDarkMode = !isDarkMode;
    }
    setState(() {
      qrView = QrImageView(
        data: input,
        version: QrVersions.auto,
        eyeStyle: QrEyeStyle(
          color: isDarkMode ? Colors.white : Colors.black,
          eyeShape: QrEyeShape.square,
        ),
        dataModuleStyle: QrDataModuleStyle(
          color: isDarkMode ? Colors.white : Colors.black,
          dataModuleShape: QrDataModuleShape.square,
        ),
      );
    });
  }

  Future<Uint8List> _generatePngBytes() async {
    const double imageSize = 1024.0;
    const double padding = 64.0;
    const double qrSize = imageSize - (padding * 2);

    final qrPainter = QrPainter(data: input, version: QrVersions.auto);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final backgroundPaint = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawRect(Rect.fromLTWH(0, 0, imageSize, imageSize), backgroundPaint);
    canvas.translate(padding, padding);

    qrPainter.paint(canvas, const Size(qrSize, qrSize));
    final picture = recorder.endRecording();

    final ui.Image qrImage = await picture.toImage(
      imageSize.toInt(),
      imageSize.toInt(),
    );

    final ByteData? byteData = await qrImage.toByteData(
      format: ui.ImageByteFormat.png,
    );

    return byteData!.buffer.asUint8List();
  }

  void _downloadPng() async {
    _regenerate(false);
    Uint8List pngBytes = await _generatePngBytes();
    _saveFile(pngBytes, "png");
  }

  void _copyPng() async {
    _regenerate(false);
    Uint8List pngBytes = await _generatePngBytes();
    await Pasteboard.writeImage(pngBytes);
    WidgetsBinding.instance.addPostFrameCallback(
      (timeStamp) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Copied sucessfully"),
          showCloseIcon: true,
          behavior: SnackBarBehavior.floating,
        ),
      ),
    );
  }

  void _sharePng() async {
    _regenerate(false);
    Uint8List pngBytes = await _generatePngBytes();
    final xFile = XFile.fromData(
      pngBytes,
      mimeType: 'image/png',
      name: 'qr_code.png',
    );

    await SharePlus.instance.share(ShareParams(files: [xFile]));
  }

  void _downloadSvg() async {
    _regenerate(false);
    final qrCode = QrCode.fromData(
      data: input,
      errorCorrectLevel: QrErrorCorrectLevel.L,
    );
    final qrImage = QrImage(qrCode);

    final int moduleCount = qrImage.moduleCount;
    const int padding = 4;
    final int totalSize = moduleCount + (padding * 2);

    final StringBuffer svgBuilder = StringBuffer();

    svgBuilder.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    svgBuilder.writeln(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $totalSize $totalSize">',
    );

    svgBuilder.writeln(
      '  <rect width="$totalSize" height="$totalSize" fill="#ffffff"/>',
    );

    svgBuilder.write('  <path fill="#000000" d="');

    for (int x = 0; x < moduleCount; x++) {
      for (int y = 0; y < moduleCount; y++) {
        if (qrImage.isDark(y, x)) {
          svgBuilder.write('M${x + padding},${y + padding} h1 v1 h-1 Z ');
        }
      }
    }

    svgBuilder.writeln('"/>');
    svgBuilder.writeln('</svg>');

    final String svgString = svgBuilder.toString();
    final Uint8List svgBytes = Uint8List.fromList(utf8.encode(svgString));
    _saveFile(svgBytes, "svg");
  }

  void _saveFile(Uint8List bytes, String extension) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    await FilePicker.platform.saveFile(
      dialogTitle: 'Select output file',
      fileName: 'qr_$timestamp.$extension',
      bytes: bytes,
    );

    WidgetsBinding.instance.addPostFrameCallback(
      (timeStamp) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Saved sucessfully"),
          showCloseIcon: true,
          behavior: SnackBarBehavior.floating,
        ),
      ),
    );
  }
}
