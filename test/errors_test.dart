import 'package:flutter_test/flutter_test.dart';
import 'package:it_navigator/services/errors.dart';

void main() {
  test('нет сети: понятное сообщение без технических слов', () {
    final text = friendlyError(Exception(
        "ClientException with SocketException: Failed host lookup: 'x.supabase.co' (OS Error: No address associated with hostname, errno = 7)"));
    expect(text, contains('Не удаётся связаться с сервером'));
    expect(text.contains('SocketException'), isFalse);
  });

  test('ошибки входа и регистрации', () {
    expect(friendlyError(Exception('Invalid login credentials')), 'Неверная почта или пароль.');
    expect(friendlyError(Exception('User already registered')), contains('уже зарегистрирован'));
    expect(friendlyError(Exception('Email not confirmed')), contains('не подтверждена'));
    expect(friendlyError(Exception('Password should be at least 6 characters')), contains('не меньше 6'));
    expect(friendlyError(Exception('email rate limit exceeded')), contains('Слишком много попыток'));
  });

  test('ошибки базы данных', () {
    expect(friendlyError(Exception('PostgrestException(message: permission denied, code: 42501)')), contains('Нет прав'));
    expect(friendlyError(Exception('Could not find the table public.profiles (PGRST205)')), contains('schema.sql'));
  });

  test('неизвестная ошибка не показывает технический текст', () {
    final text = friendlyError(Exception('странный сбой xyz'));
    expect(text, 'Что-то пошло не так. Попробуйте ещё раз.');
  });
}
