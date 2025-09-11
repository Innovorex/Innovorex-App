class AppConstants {
  static const String appName = 'Innovorex AI';
  
  // OpenRouter API Configuration
  static const String openRouterApiKey = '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';
  static const String openRouterBaseUrl = 'https://openrouter.ai/api/v1';
  static const String llmModel = 'meta-llama/llama-3.3-70b-instruct:free';
  
  // Backend API Configuration
  static const String backendBaseUrl = 'https://backendai.innovorex.co.in';
  static const String frontendBaseUrl = 'https://ai.innovorex.co.in';
  static const String erpNextApiEndpoint = '/api/erpnext';
  static const String aiApiEndpoint = '/api/ai';
  
  // ERPNext Configuration
  static const String erpNextBaseUrl = 'https://erpeducation.innovorex.co.in';
  static const String erpNextApiKey = '4f48dc387a162db';
  static const String erpNextApiSecret = 'e439be44bcda6b6';
  
  // Hardcoded Credentials
  static const Map<String, Map<String, String>> users = {
    'admin@innovorex.ai': {
      'password': 'Innovorex@123',
      'role': 'admin',
      'name': 'Admin User'
    },
    'instructor@innovorex.ai': {
      'password': 'Innovorex@123',
      'role': 'instructor',
      'name': 'Instructor User'
    },
    'student@innovorex.ai': {
      'password': 'Innovorex@123',
      'role': 'student',
      'name': 'Student User'
    },
  };
  
  // Storage Keys
  static const String userTokenKey = 'user_token';
  static const String userRoleKey = 'user_role';
  static const String userEmailKey = 'user_email';
  static const String userNameKey = 'user_name';
}