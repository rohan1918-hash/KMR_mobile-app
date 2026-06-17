class ApiConstants {
  ApiConstants._();

  // Physical device → Mac's WiFi IP (both must be on same network)
  // Android emulator → use http://10.0.2.2:8080
  // iOS simulator → use http://127.0.0.1:8080
  static const String baseUrl = 'https://imperatorially-objectivistic-ninfa.ngrok-free.dev';

  static const String register  = '/api/auth/register';
  static const String login     = '/api/auth/login';
  static const String logout    = '/api/auth/logout';
  static const String me        = '/api/auth/me';
  static const String sendOtp   = '/api/auth/send-otp';
  static const String verifyOtp = '/api/auth/verify-otp';
}
