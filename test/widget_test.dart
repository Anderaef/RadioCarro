import 'package:flutter_test/flutter_test.dart';
import 'package:mi_radio/tema.dart';

void main() {
  test('formato de hora', () {
    expect(horaTexto(DateTime(2026, 1, 1, 7, 5)), '07:05');
  });

  test('fecha en español', () {
    expect(fechaLarga(DateTime(2026, 11, 29)), 'Domingo, 29 de noviembre');
  });
}
