/// Auth and recognition run in the same local Django project.
class ApiConfig {
  static const authBase = String.fromEnvironment(
    'MYGUIDE_AUTH_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static const recognitionBase = String.fromEnvironment(
    'MYGUIDE_RECOGNITION_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static Uri auth(String path) => Uri.parse('$authBase$path');

  static Uri recognition(String path) => Uri.parse('$recognitionBase$path');
}
