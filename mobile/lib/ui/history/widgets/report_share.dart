import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../domain/models/report_file.dart';

/// Hands [file] to the system share sheet, anchored to [origin].
typedef ReportSharer = Future<void> Function(ReportFile file, {Rect? origin});

/// How a report leaves the app: the share sheet, or a download on a browser
/// that can't share files. Tests override it: flutter_test has no share sheet.
final reportSharerProvider = Provider<ReportSharer>((ref) => _share);

Future<void> _share(ReportFile file, {Rect? origin}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(file.bytes, mimeType: 'application/pdf')],
      // `XFile.name` is ignored on most platforms
      fileNameOverrides: [file.name],
      subject: 'Relatório de auditoria',
      // Required on iPad, where the sheet is a popover
      sharePositionOrigin: origin,
    ),
  );
}
