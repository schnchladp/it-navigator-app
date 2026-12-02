import 'package:flutter/foundation.dart';

/// Превращает любую техническую ошибку в понятное сообщение на русском.
/// Исходный текст ошибки пользователю не показываем, он пишется только в консоль разработчика.
String friendlyError(Object error) {
  final raw = error.toString();
  debugPrint('Ошибка: $raw');
  final t = raw.toLowerCase();

  bool has(List<String> parts) => parts.any(t.contains);

  // Сеть проверяем первой: ошибки Supabase при обрыве связи тоже содержат эти слова.
  if (has([
    'socketexception',
    'failed host lookup',
    'no address associated',
    'clientexception',
    'connection refused',
    'connection reset',
    'connection closed',
    'connection terminated',
    'network is unreachable',
    'handshakeexception',
    'timeoutexception',
    'timed out',
    'authretryablefetchexception',
  ])) {
    return 'Не удаётся связаться с сервером. Проверьте интернет и повторите попытку. '
        'Если сеть работает, сервис может быть недоступен у вашего провайдера: '
        'попробуйте другую сеть (например, мобильный интернет вместо Wi-Fi) или VPN.';
  }
  if (has(['invalid login credentials', 'invalid_credentials'])) {
    return 'Неверная почта или пароль.';
  }
  if (has(['already registered', 'already been registered', 'user_already_exists'])) {
    return 'Этот адрес уже зарегистрирован. Попробуйте войти.';
  }
  if (has(['weak_password', 'password should be', 'at least 6 characters', 'password is too'])) {
    return 'Пароль слишком короткий или простой: нужно не меньше 6 символов.';
  }
  if (has(['email not confirmed', 'email_not_confirmed'])) {
    return 'Почта не подтверждена. Перейдите по ссылке из письма и войдите снова.';
  }
  if (has(['email_address_invalid', 'invalid format', 'unable to validate email', 'invalid email'])) {
    return 'Проверьте адрес почты: он указан неверно.';
  }
  if (has(['rate limit', 'rate_limit', 'too many', 'over_email_send_rate_limit'])) {
    return 'Слишком много попыток. Подождите несколько минут и повторите.';
  }
  if (has(['signup is disabled', 'signups not allowed', 'signup_disabled'])) {
    return 'Регистрация сейчас отключена.';
  }
  if (has(['invalid api key', 'no api key', 'apikey', 'invalid jwt'])) {
    return 'Сервер не принял ключ приложения. Проверьте ключ Supabase в настройках запуска.';
  }
  if (has(['jwt expired', 'session_not_found', 'refresh_token_not_found'])) {
    return 'Сессия истекла. Войдите заново.';
  }
  if (has(['42501', 'permission denied', 'row-level security', 'violates row-level'])) {
    return 'Нет прав на это действие. Войдите в аккаунт и повторите.';
  }
  if (has(['42p01', 'pgrst205', 'could not find the table', 'does not exist'])) {
    return 'В базе данных нет нужных таблиц. Выполните supabase/schema.sql в Supabase.';
  }
  if (has(['statuscode: 500', 'statuscode: 502', 'statuscode: 503', 'statuscode: 504', 'internal server error'])) {
    return 'Сервис временно недоступен. Попробуйте позже.';
  }
  return 'Что-то пошло не так. Попробуйте ещё раз.';
}
