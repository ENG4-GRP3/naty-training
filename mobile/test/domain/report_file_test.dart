import 'package:flutter_test/flutter_test.dart';
import 'package:training/domain/models/report_file.dart';

void main() {
  final first = DateTime(2026, 11, 1);
  final last = DateTime(2026, 11, 30, 18);

  test('names only what the report is limited to', () {
    expect(auditReportName(), 'auditoria.pdf');
    expect(
      auditReportName(businessName: 'Distribuidora Norte'),
      'auditoria-distribuidora-norte.pdf',
    );
    expect(
      auditReportName(from: first, to: last),
      'auditoria-2026-11-01-a-2026-11-30.pdf',
    );
    expect(
      auditReportName(businessName: 'Norte', from: first, to: first),
      'auditoria-norte-2026-11-01.pdf',
    );
  });

  test('keeps only what every file system takes', () {
    expect(
      auditReportName(businessName: ' Pão & Cia. / São João: "Matriz" '),
      'auditoria-pao-cia-sao-joao-matriz.pdf',
    );
    expect(auditReportName(businessName: '***'), 'auditoria.pdf');
    expect(
      auditReportName(businessName: 'Comércio ${'muito ' * 20}longo'),
      'auditoria-comercio-muito-muito-muito-muito-muito-m.pdf',
    );
  });
}
