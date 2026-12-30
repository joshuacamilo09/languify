import 'package:flutter_test/flutter_test.dart';
import 'package:languify_app/shared/models/language.dart';

void main() {
  test('a pesquisa ignora acentos e maiúsculas', () {
    final spanish = Language.of('es-ES');
    expect(spanish.matches('ESPANOL'), isTrue);
    expect(spanish.matches('espanhol'), isTrue);
    expect(spanish.matches('francês'), isFalse);
  });

  test('uma pesquisa vazia mostra todas as línguas', () {
    expect(Language.all.where((l) => l.matches('  ')), hasLength(Language.all.length));
  });

  test('um código desconhecido não rebenta', () {
    expect(Language.of('xx-XX').name, 'xx-XX');
  });

  test('pair mostra as etiquetas curtas', () {
    expect(Language.pair('pt-PT', 'es-ES'), 'PT ⇄ ES');
  });
}
