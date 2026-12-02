/// Настройки подключения. Передаются при запуске:
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=ваш_anon_ключ
///
/// Ключ anon публичный: его можно держать в приложении, данные защищены правилами RLS (supabase/schema.sql).
/// Ключ service_role в приложение класть нельзя.
const String kSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String kSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Подключена ли облачная база. Если нет, приложение работает на встроенных данных.
bool get supabaseConfigured => kSupabaseUrl.isNotEmpty && kSupabaseAnonKey.isNotEmpty;

/// Название приложения в интерфейсе.
const String kAppName = 'IT Навигатор';
