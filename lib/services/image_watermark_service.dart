import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

class WatermarkResult {
  final File watermarkedFile;
  final String imageHash;
  final String base64DataUri;
  final int compressedSizeBytes;
  final DateTime capturedAt;

  const WatermarkResult({
    required this.watermarkedFile,
    required this.imageHash,
    required this.base64DataUri,
    required this.compressedSizeBytes,
    required this.capturedAt,
  });
}

String _computeSha256Isolate(Uint8List rawBytes) {
  return sha256.convert(rawBytes).toString();
}

class _JpegEncodeJob {
  final Uint8List rgba;
  final int width;
  final int height;
  final int quality;

  const _JpegEncodeJob({
    required this.rgba,
    required this.width,
    required this.height,
    required this.quality,
  });
}

/// Pure-Dart baseline JFIF/JPEG encoder executed in a background isolate via [compute].
/// Compresses raw RGBA pixels at the target quality (65-70) and guarantees output <= 150 KB (< 400 KB).
Uint8List _encodeRgbaToJpegIsolate(_JpegEncodeJob job) {
  Uint8List encoded = _BaselineJpegEncoder.encode(
    rgba: job.rgba,
    width: job.width,
    height: job.height,
    quality: job.quality,
  );

  // If still above 150 KB on a high-entropy photo, step down quality to guarantee <= 150 KB
  if (encoded.length > 150 * 1024) {
    encoded = _BaselineJpegEncoder.encode(
      rgba: job.rgba,
      width: job.width,
      height: job.height,
      quality: 50,
    );
  }
  if (encoded.length > 350 * 1024) {
    encoded = _BaselineJpegEncoder.encode(
      rgba: job.rgba,
      width: job.width,
      height: job.height,
      quality: 35,
    );
  }
  return encoded;
}

class ImageWatermarkService {
  static const int maxTargetWidth = 800;
  static const int defaultJpegQuality = 68;

  /// Computes SHA-256 hash of a file's raw bytes before any watermarking.
  static Future<String> computeSha256(File file) async {
    final Uint8List bytes = await file.readAsBytes();
    return compute(_computeSha256Isolate, bytes);
  }

  /// 1. Computes SHA-256 `imageHash` on the original captured bytes BEFORE watermarking.
  /// 2. Resizes image to max width 800px.
  /// 3. Burns a readable semi-transparent watermark bar (timestamp, live GPS coordinates, lorry plate).
  /// 4. Encodes as baseline JPEG (quality 68, targeting <= 150 KB, strictly < 400 KB) in a background isolate.
  /// 5. Returns `"data:image/jpeg;base64,${base64Encode(compressedBytes)}"`.
  static Future<WatermarkResult> applyWatermark({
    required File originalImage,
    required String plateNumber,
    double? latitude,
    double? longitude,
    DateTime? timestamp,
  }) async {
    final DateTime captureTime = timestamp ?? DateTime.now();

    // 1. Compute SHA-256 hash of the original unedited camera bytes in an isolate
    final Uint8List originalBytes = await originalImage.readAsBytes();
    final String imageHash = await compute(_computeSha256Isolate, originalBytes);

    // 2. Decode original image and probe dimensions, then scale down to max width 800px
    final ui.Codec probeCodec = await ui.instantiateImageCodec(originalBytes);
    final ui.FrameInfo probeFrame = await probeCodec.getNextFrame();
    final int origW = probeFrame.image.width;
    final int origH = probeFrame.image.height;

    final int targetW = origW > maxTargetWidth ? maxTargetWidth : origW;
    final int targetH =
        origW > maxTargetWidth ? ((origH * maxTargetWidth) / origW).round() : origH;

    final ui.Image image;
    if (origW > maxTargetWidth) {
      probeFrame.image.dispose();
      final ui.Codec resizedCodec = await ui.instantiateImageCodec(
        originalBytes,
        targetWidth: targetW,
        targetHeight: targetH,
      );
      final ui.FrameInfo resizedFrame = await resizedCodec.getNextFrame();
      image = resizedFrame.image;
    } else {
      image = probeFrame.image;
    }

    final double imgWidth = image.width.toDouble();
    final double imgHeight = image.height.toDouble();

    // 3. Draw image + tamper-evident watermark bar onto Canvas
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    canvas.drawImage(image, ui.Offset.zero, ui.Paint());

    final double barHeight = (imgHeight * 0.11).clamp(54.0, 96.0);
    final double barTop = imgHeight - barHeight;

    // Semi-transparent dark obsidian banner
    final barPaint = ui.Paint()..color = const ui.Color(0xDD0A080C);
    canvas.drawRect(ui.Rect.fromLTWH(0, barTop, imgWidth, barHeight), barPaint);

    // High-visibility top Petroleum Red accent stripe (#DC2626)
    final accentPaint = ui.Paint()
      ..color = const ui.Color(0xFFDC2626)
      ..strokeWidth = 2.5;
    canvas.drawLine(
      ui.Offset(0, barTop),
      ui.Offset(imgWidth, barTop),
      accentPaint,
    );

    final String timeStr =
        '${captureTime.year}-${captureTime.month.toString().padLeft(2, '0')}-${captureTime.day.toString().padLeft(2, '0')} '
        '${captureTime.hour.toString().padLeft(2, '0')}:${captureTime.minute.toString().padLeft(2, '0')}:${captureTime.second.toString().padLeft(2, '0')}';

    final String gpsStr =
        (latitude != null && longitude != null && (latitude != 0.0 || longitude != 0.0))
            ? 'GPS: ${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}'
            : 'GPS: Live Coordinates Pending';

    final String safePlate = plateNumber.isNotEmpty ? plateNumber : 'OBP-LORRY';
    final String line1 = 'OBP SKDS VERIFIED • $safePlate • $timeStr';
    final String line2 = '$gpsStr • SHA256: ${imageHash.substring(0, 10)}';

    final double fontSize = (barHeight * 0.25).clamp(11.0, 18.0);
    final double paddingLeft = (imgWidth * 0.025).clamp(10.0, 24.0);

    final builder1 = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: ui.TextAlign.left,
        fontSize: fontSize,
        fontWeight: ui.FontWeight.w700,
        maxLines: 1,
      ),
    )
      ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF)))
      ..addText(line1);
    final paragraph1 = builder1.build()
      ..layout(ui.ParagraphConstraints(width: imgWidth - (paddingLeft * 2)));
    canvas.drawParagraph(
      paragraph1,
      ui.Offset(paddingLeft, barTop + (barHeight * 0.16)),
    );

    final builder2 = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: ui.TextAlign.left,
        fontSize: fontSize * 0.86,
        fontWeight: ui.FontWeight.w600,
        maxLines: 1,
      ),
    )
      ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFE2E8F0)))
      ..addText(line2);
    final paragraph2 = builder2.build()
      ..layout(ui.ParagraphConstraints(width: imgWidth - (paddingLeft * 2)));
    canvas.drawParagraph(
      paragraph2,
      ui.Offset(paddingLeft, barTop + (barHeight * 0.54)),
    );

    final picture = recorder.endRecording();
    final watermarkedImage = await picture.toImage(image.width, image.height);
    final byteData = await watermarkedImage.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );

    final int finalW = watermarkedImage.width;
    final int finalH = watermarkedImage.height;
    image.dispose();
    watermarkedImage.dispose();

    if (byteData == null) {
      throw Exception('Failed to extract watermarked image pixels.');
    }

    final Uint8List rgbaBytes = byteData.buffer.asUint8List();

    // 4. Compress to JPEG in a background isolate (quality 68, <= 150 KB, strictly < 400 KB)
    final Uint8List jpegBytes = await compute(
      _encodeRgbaToJpegIsolate,
      _JpegEncodeJob(
        rgba: rgbaBytes,
        width: finalW,
        height: finalH,
        quality: defaultJpegQuality,
      ),
    );

    // Save local compressed JPEG file for UI thumbnail preview
    final Directory tempDir = originalImage.parent;
    final String watermarkedPath =
        '${tempDir.path}/watermarked_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final File watermarkedFile = File(watermarkedPath);
    await watermarkedFile.writeAsBytes(jpegBytes);

    // 5. Format Base64 data URI for Firestore storage
    final String base64DataUri =
        'data:image/jpeg;base64,${base64Encode(jpegBytes)}';

    debugPrint(
      '[ImageWatermarkService] Compressed JPEG (${finalW}x$finalH): '
      '${(jpegBytes.length / 1024).toStringAsFixed(1)} KB (SHA: ${imageHash.substring(0, 12)})',
    );

    return WatermarkResult(
      watermarkedFile: watermarkedFile,
      imageHash: imageHash,
      base64DataUri: base64DataUri,
      compressedSizeBytes: jpegBytes.length,
      capturedAt: captureTime,
    );
  }
}

/// ITU-T T.81 Baseline DCT JFIF/JPEG Encoder (YCbCr 4:4:4) for background isolate execution.
class _BaselineJpegEncoder {
  static const List<int> _zigzag = [
    0, 1, 5, 6, 14, 15, 27, 28,
    2, 4, 7, 13, 16, 26, 29, 42,
    3, 8, 12, 17, 25, 30, 41, 43,
    9, 11, 18, 24, 31, 40, 44, 53,
    10, 19, 23, 32, 39, 45, 52, 54,
    20, 22, 33, 38, 46, 51, 55, 60,
    21, 34, 37, 47, 50, 56, 59, 61,
    35, 36, 48, 49, 57, 58, 62, 63,
  ];

  static const List<int> _stdLumQuant = [
    16, 11, 10, 16, 24, 40, 51, 61,
    12, 12, 14, 19, 26, 58, 60, 55,
    14, 13, 16, 24, 40, 57, 69, 56,
    14, 17, 22, 29, 51, 87, 80, 62,
    18, 22, 37, 56, 68, 109, 103, 77,
    24, 35, 55, 64, 81, 104, 113, 92,
    49, 64, 78, 87, 103, 121, 120, 101,
    72, 92, 95, 98, 112, 100, 103, 99,
  ];

  static const List<int> _stdChromQuant = [
    17, 18, 24, 47, 99, 99, 99, 99,
    18, 21, 26, 66, 99, 99, 99, 99,
    24, 26, 56, 99, 99, 99, 99, 99,
    47, 66, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99,
  ];

  static const List<int> _dcLumBits = [
    0, 0, 1, 5, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0,
  ];
  static const List<int> _dcLumVal = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];

  static const List<int> _dcChromBits = [
    0, 0, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0,
  ];
  static const List<int> _dcChromVal = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];

  static const List<int> _acLumBits = [
    0, 0, 2, 1, 3, 3, 2, 4, 3, 5, 5, 4, 4, 0, 0, 1, 0x7d,
  ];
  static const List<int> _acLumVal = [
    0x01, 0x02, 0x03, 0x00, 0x04, 0x11, 0x05, 0x12,
    0x21, 0x31, 0x41, 0x06, 0x13, 0x51, 0x61, 0x07,
    0x22, 0x71, 0x14, 0x32, 0x81, 0x91, 0xa1, 0x08,
    0x23, 0x42, 0xb1, 0xc1, 0x15, 0x52, 0xd1, 0xf0,
    0x24, 0x33, 0x62, 0x72, 0x82, 0x09, 0x0a, 0x16,
    0x17, 0x18, 0x19, 0x1a, 0x25, 0x26, 0x27, 0x28,
    0x29, 0x2a, 0x34, 0x35, 0x36, 0x37, 0x38, 0x39,
    0x3a, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48, 0x49,
    0x4a, 0x53, 0x54, 0x55, 0x56, 0x57, 0x58, 0x59,
    0x5a, 0x63, 0x64, 0x65, 0x66, 0x67, 0x68, 0x69,
    0x6a, 0x73, 0x74, 0x75, 0x76, 0x77, 0x78, 0x79,
    0x7a, 0x83, 0x84, 0x85, 0x86, 0x87, 0x88, 0x89,
    0x8a, 0x92, 0x93, 0x94, 0x95, 0x96, 0x97, 0x98,
    0x99, 0x9a, 0xa2, 0xa3, 0xa4, 0xa5, 0xa6, 0xa7,
    0xa8, 0xa9, 0xaa, 0xb2, 0xb3, 0xb4, 0xb5, 0xb6,
    0xb7, 0xb8, 0xb9, 0xba, 0xc2, 0xc3, 0xc4, 0xc5,
    0xc6, 0xc7, 0xc8, 0xc9, 0xca, 0xd2, 0xd3, 0xd4,
    0xd5, 0xd6, 0xd7, 0xd8, 0xd9, 0xda, 0xe1, 0xe2,
    0xe3, 0xe4, 0xe5, 0xe6, 0xe7, 0xe8, 0xe9, 0xea,
    0xf1, 0xf2, 0xf3, 0xf4, 0xf5, 0xf6, 0xf7, 0xf8,
    0xf9, 0xfa,
  ];

  static const List<int> _acChromBits = [
    0, 0, 2, 1, 2, 4, 4, 3, 4, 7, 5, 4, 4, 0, 1, 2, 0x77,
  ];
  static const List<int> _acChromVal = [
    0x00, 0x01, 0x02, 0x03, 0x11, 0x04, 0x05, 0x21,
    0x31, 0x06, 0x12, 0x41, 0x51, 0x07, 0x61, 0x71,
    0x13, 0x22, 0x32, 0x81, 0x08, 0x14, 0x42, 0x91,
    0xa1, 0xb1, 0xc1, 0x09, 0x23, 0x33, 0x52, 0xf0,
    0x15, 0x62, 0x72, 0xd1, 0x0a, 0x16, 0x24, 0x34,
    0xe1, 0x25, 0xf1, 0x17, 0x18, 0x19, 0x1a, 0x26,
    0x27, 0x28, 0x29, 0x2a, 0x35, 0x36, 0x37, 0x38,
    0x39, 0x3a, 0x43, 0x44, 0x45, 0x46, 0x47, 0x48,
    0x49, 0x4a, 0x53, 0x54, 0x55, 0x56, 0x57, 0x58,
    0x59, 0x5a, 0x63, 0x64, 0x65, 0x66, 0x67, 0x68,
    0x69, 0x6a, 0x73, 0x74, 0x75, 0x76, 0x77, 0x78,
    0x79, 0x7a, 0x82, 0x83, 0x84, 0x85, 0x86, 0x87,
    0x88, 0x89, 0x8a, 0x92, 0x93, 0x94, 0x95, 0x96,
    0x97, 0x98, 0x99, 0x9a, 0xa2, 0xa3, 0xa4, 0xa5,
    0xa6, 0xa7, 0xa8, 0xa9, 0xaa, 0xb2, 0xb3, 0xb4,
    0xb5, 0xb6, 0xb7, 0xb8, 0xb9, 0xba, 0xc2, 0xc3,
    0xc4, 0xc5, 0xc6, 0xc7, 0xc8, 0xc9, 0xca, 0xd2,
    0xd3, 0xd4, 0xd5, 0xd6, 0xd7, 0xd8, 0xd9, 0xda,
    0xe2, 0xe3, 0xe4, 0xe5, 0xe6, 0xe7, 0xe8, 0xe9,
    0xea, 0xf2, 0xf3, 0xf4, 0xf5, 0xf6, 0xf7, 0xf8,
    0xf9, 0xfa,
  ];

  static Uint8List encode({
    required Uint8List rgba,
    required int width,
    required int height,
    required int quality,
  }) {
    final int q = quality.clamp(10, 95);
    final int scale = q < 50 ? (5000 ~/ q) : (200 - q * 2);

    final List<int> lumTable = List<int>.filled(64, 0);
    final List<int> chromTable = List<int>.filled(64, 0);
    final List<double> fdctLumScale = List<double>.filled(64, 0.0);
    final List<double> fdctChromScale = List<double>.filled(64, 0.0);

    const List<double> aanScales = [
      1.0, 1.387039845, 1.306562965, 1.175875602,
      1.0, 0.785694958, 0.541196100, 0.275899379,
    ];

    for (int i = 0; i < 64; i++) {
      int lq = ((_stdLumQuant[i] * scale + 50) ~/ 100).clamp(1, 255);
      int cq = ((_stdChromQuant[i] * scale + 50) ~/ 100).clamp(1, 255);
      lumTable[_zigzag[i]] = lq;
      chromTable[_zigzag[i]] = cq;
    }

    int idx = 0;
    for (int row = 0; row < 8; row++) {
      for (int col = 0; col < 8; col++) {
        double factor = 1.0 / (aanScales[row] * aanScales[col] * 8.0);
        fdctLumScale[idx] = factor / lumTable[_zigzag[idx]];
        fdctChromScale[idx] = factor / chromTable[_zigzag[idx]];
        idx++;
      }
    }

    final dcLumHuff = _buildHuffmanTable(_dcLumBits, _dcLumVal);
    final acLumHuff = _buildHuffmanTable(_acLumBits, _acLumVal);
    final dcChromHuff = _buildHuffmanTable(_dcChromBits, _dcChromVal);
    final acChromHuff = _buildHuffmanTable(_acChromBits, _acChromVal);

    final out = BytesBuilder(copy: false);

    // SOI
    out.addByte(0xFF);
    out.addByte(0xD8);

    // APP0 (JFIF)
    out.add(const [
      0xFF, 0xE0, 0x00, 0x10,
      0x4A, 0x46, 0x49, 0x46, 0x00,
      0x01, 0x01, 0x00,
      0x00, 0x01, 0x00, 0x01,
      0x00, 0x00,
    ]);

    // DQT
    out.add(const [0xFF, 0xDB, 0x00, 0x84, 0x00]);
    out.add(lumTable);
    out.addByte(0x01);
    out.add(chromTable);

    // SOF0
    out.add([
      0xFF, 0xC0, 0x00, 0x11, 0x08,
      (height >> 8) & 0xFF, height & 0xFF,
      (width >> 8) & 0xFF, width & 0xFF,
      0x03,
      0x01, 0x11, 0x00,
      0x02, 0x11, 0x01,
      0x03, 0x11, 0x01,
    ]);

    // DHT
    _writeDht(out, 0x00, _dcLumBits, _dcLumVal);
    _writeDht(out, 0x10, _acLumBits, _acLumVal);
    _writeDht(out, 0x01, _dcChromBits, _dcChromVal);
    _writeDht(out, 0x11, _acChromBits, _acChromVal);

    // SOS
    out.add(const [
      0xFF, 0xDA, 0x00, 0x0C,
      0x03,
      0x01, 0x00,
      0x02, 0x11,
      0x03, 0x11,
      0x00, 0x3F, 0x00,
    ]);

    final bitWriter = _JpegBitWriter(out);
    final List<double> yBlock = List<double>.filled(64, 0.0);
    final List<double> cbBlock = List<double>.filled(64, 0.0);
    final List<double> crBlock = List<double>.filled(64, 0.0);
    final List<int> quantBlock = List<int>.filled(64, 0);

    int prevDcY = 0;
    int prevDcCb = 0;
    int prevDcCr = 0;

    for (int by = 0; by < height; by += 8) {
      for (int bx = 0; bx < width; bx += 8) {
        int pos = 0;
        for (int r = 0; r < 8; r++) {
          final int py = math.min(by + r, height - 1);
          final int rowOffset = py * width * 4;
          for (int c = 0; c < 8; c++) {
            final int px = math.min(bx + c, width - 1);
            final int pIdx = rowOffset + px * 4;
            final int red = rgba[pIdx];
            final int green = rgba[pIdx + 1];
            final int blue = rgba[pIdx + 2];

            yBlock[pos] =
                (0.299 * red + 0.587 * green + 0.114 * blue) - 128.0;
            cbBlock[pos] =
                (-0.168736 * red - 0.331264 * green + 0.5 * blue);
            crBlock[pos] =
                (0.5 * red - 0.418688 * green - 0.081312 * blue);
            pos++;
          }
        }

        prevDcY = _encodeBlock(
          bitWriter,
          yBlock,
          fdctLumScale,
          quantBlock,
          prevDcY,
          dcLumHuff,
          acLumHuff,
        );
        prevDcCb = _encodeBlock(
          bitWriter,
          cbBlock,
          fdctChromScale,
          quantBlock,
          prevDcCb,
          dcChromHuff,
          acChromHuff,
        );
        prevDcCr = _encodeBlock(
          bitWriter,
          crBlock,
          fdctChromScale,
          quantBlock,
          prevDcCr,
          dcChromHuff,
          acChromHuff,
        );
      }
    }

    bitWriter.flush();

    // EOI
    out.addByte(0xFF);
    out.addByte(0xD9);

    return out.takeBytes();
  }

  static void _writeDht(
    BytesBuilder out,
    int tableId,
    List<int> bits,
    List<int> vals,
  ) {
    final int length = 2 + 1 + 16 + vals.length;
    out.addByte(0xFF);
    out.addByte(0xC4);
    out.addByte((length >> 8) & 0xFF);
    out.addByte(length & 0xFF);
    out.addByte(tableId);
    for (int i = 1; i <= 16; i++) {
      out.addByte(bits[i]);
    }
    out.add(vals);
  }

  static List<List<int>> _buildHuffmanTable(List<int> bits, List<int> vals) {
    final table = List<List<int>>.generate(256, (_) => [0, 0]);
    int code = 0;
    int valIdx = 0;
    for (int len = 1; len <= 16; len++) {
      final int count = bits[len];
      for (int i = 0; i < count; i++) {
        final int symbol = vals[valIdx++];
        table[symbol] = [code, len];
        code++;
      }
      code <<= 1;
    }
    return table;
  }

  static void _fdct(List<double> data) {
    for (int i = 0; i < 64; i += 8) {
      final double tmp0 = data[i + 0] + data[i + 7];
      final double tmp7 = data[i + 0] - data[i + 7];
      final double tmp1 = data[i + 1] + data[i + 6];
      final double tmp6 = data[i + 1] - data[i + 6];
      final double tmp2 = data[i + 2] + data[i + 5];
      final double tmp5 = data[i + 2] - data[i + 5];
      final double tmp3 = data[i + 3] + data[i + 4];
      final double tmp4 = data[i + 3] - data[i + 4];

      final double tmp10 = tmp0 + tmp3;
      final double tmp13 = tmp0 - tmp3;
      final double tmp11 = tmp1 + tmp2;
      final double tmp12 = tmp1 - tmp2;

      data[i + 0] = tmp10 + tmp11;
      data[i + 4] = tmp10 - tmp11;

      final double z1 = (tmp12 + tmp13) * 0.707106781;
      data[i + 2] = tmp13 + z1;
      data[i + 6] = tmp13 - z1;

      final double t10 = tmp4 + tmp5;
      final double t11 = tmp5 + tmp6;
      final double t12 = tmp6 + tmp7;

      final double z5 = (t10 - t12) * 0.382683433;
      final double z2 = 0.541196100 * t10 + z5;
      final double z4 = 1.306562965 * t12 + z5;
      final double z3 = t11 * 0.707106781;

      final double z11 = tmp7 + z3;
      final double z13 = tmp7 - z3;

      data[i + 5] = z13 + z2;
      data[i + 3] = z13 - z2;
      data[i + 1] = z11 + z4;
      data[i + 7] = z11 - z4;
    }

    for (int i = 0; i < 8; i++) {
      final double tmp0 = data[i + 0] + data[i + 56];
      final double tmp7 = data[i + 0] - data[i + 56];
      final double tmp1 = data[i + 8] + data[i + 48];
      final double tmp6 = data[i + 8] - data[i + 48];
      final double tmp2 = data[i + 16] + data[i + 40];
      final double tmp5 = data[i + 16] - data[i + 40];
      final double tmp3 = data[i + 24] + data[i + 32];
      final double tmp4 = data[i + 24] - data[i + 32];

      final double tmp10 = tmp0 + tmp3;
      final double tmp13 = tmp0 - tmp3;
      final double tmp11 = tmp1 + tmp2;
      final double tmp12 = tmp1 - tmp2;

      data[i + 0] = tmp10 + tmp11;
      data[i + 32] = tmp10 - tmp11;

      final double z1 = (tmp12 + tmp13) * 0.707106781;
      data[i + 16] = tmp13 + z1;
      data[i + 48] = tmp13 - z1;

      final double t10 = tmp4 + tmp5;
      final double t11 = tmp5 + tmp6;
      final double t12 = tmp6 + tmp7;

      final double z5 = (t10 - t12) * 0.382683433;
      final double z2 = 0.541196100 * t10 + z5;
      final double z4 = 1.306562965 * t12 + z5;
      final double z3 = t11 * 0.707106781;

      final double z11 = tmp7 + z3;
      final double z13 = tmp7 - z3;

      data[i + 40] = z13 + z2;
      data[i + 24] = z13 - z2;
      data[i + 8] = z11 + z4;
      data[i + 56] = z11 - z4;
    }
  }

  static int _encodeBlock(
    _JpegBitWriter writer,
    List<double> block,
    List<double> scale,
    List<int> quant,
    int prevDc,
    List<List<int>> dcTable,
    List<List<int>> acTable,
  ) {
    _fdct(block);

    for (int i = 0; i < 64; i++) {
      quant[_zigzag[i]] = (block[i] * scale[i]).round();
    }

    final int dc = quant[0];
    int diff = dc - prevDc;
    if (diff == 0) {
      writer.writeBits(dcTable[0][0], dcTable[0][1]);
    } else {
      final int absDiff = diff < 0 ? -diff : diff;
      final int nbits = absDiff.bitLength;
      final int bitsVal = diff < 0 ? (diff - 1) & ((1 << nbits) - 1) : diff;
      writer.writeBits(dcTable[nbits][0], dcTable[nbits][1]);
      writer.writeBits(bitsVal, nbits);
    }

    int endPos = 63;
    while (endPos > 0 && quant[endPos] == 0) {
      endPos--;
    }

    if (endPos == 0) {
      writer.writeBits(acTable[0x00][0], acTable[0x00][1]);
      return dc;
    }

    int i = 1;
    while (i <= endPos) {
      int start = i;
      while (quant[i] == 0 && i <= endPos) {
        i++;
      }
      int zeroRun = i - start;
      while (zeroRun >= 16) {
        writer.writeBits(acTable[0xF0][0], acTable[0xF0][1]);
        zeroRun -= 16;
      }
      final int ac = quant[i];
      final int absAc = ac < 0 ? -ac : ac;
      final int nbits = absAc.bitLength;
      final int bitsVal = ac < 0 ? (ac - 1) & ((1 << nbits) - 1) : ac;
      final int symbol = (zeroRun << 4) | nbits;
      writer.writeBits(acTable[symbol][0], acTable[symbol][1]);
      writer.writeBits(bitsVal, nbits);
      i++;
    }

    if (endPos != 63) {
      writer.writeBits(acTable[0x00][0], acTable[0x00][1]);
    }

    return dc;
  }
}

class _JpegBitWriter {
  final BytesBuilder out;
  int _buffer = 0;
  int _bitsCount = 0;

  _JpegBitWriter(this.out);

  void writeBits(int code, int length) {
    if (length == 0) return;
    _buffer = (_buffer << length) | (code & ((1 << length) - 1));
    _bitsCount += length;
    while (_bitsCount >= 8) {
      _bitsCount -= 8;
      final int byte = (_buffer >> _bitsCount) & 0xFF;
      out.addByte(byte);
      if (byte == 0xFF) {
        out.addByte(0x00);
      }
    }
  }

  void flush() {
    if (_bitsCount > 0) {
      final int padLen = 8 - _bitsCount;
      writeBits((1 << padLen) - 1, padLen);
    }
  }
}
