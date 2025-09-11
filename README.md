# Innovorex AI - Educational Platform

A Flutter-based educational platform with AI-powered knowledge base system, built for web, Android, and iOS platforms.

## Features

- **Role-Based Access Control**: Three distinct user roles (Admin, Instructor, Student)
- **ERPNext Integration**: Seamless synchronization with ERPNext for user management (Admin only)
- **Knowledge Base**: Document management system for educational materials
- **AI-Powered Chat**: LLM integration using OpenRouter's LLaMA model for document-based Q&A
- **Responsive Design**: Works seamlessly on web, mobile, and tablet devices

## Demo Credentials

| Role | Email | Password |
|------|-------|----------|
| Admin | admin@innovorex.ai | Innovorex@123 |
| Instructor | instructor@innovorex.ai | Innovorex@123 |
| Student | student@innovorex.ai | Innovorex@123 |

## Tech Stack

- **Framework**: Flutter 3.x
- **State Management**: Provider
- **Routing**: GoRouter
- **AI Model**: meta-llama/llama-3.3-70b-instruct (via OpenRouter)
- **Storage**: SharedPreferences for local data
- **UI**: Material Design 3

## Getting Started

### Prerequisites

- Flutter SDK (3.8.1 or higher)
- Dart SDK
- Android Studio / Xcode (for mobile development)
- Chrome/Edge (for web development)

### Installation

1. Clone the repository:
```bash
cd Innvorex_AI
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the application:

**Web:**
```bash
flutter run -d chrome
```

**Android:**
```bash
flutter run -d android
```

**iOS:**
```bash
flutter run -d ios
```

**Web Server (for network access):**
```bash
flutter run -d web-server --web-port 8080 --web-hostname 0.0.0.0
```

## Building for Production

### Web Build
```bash
flutter build web
```

### Android Build
```bash
flutter build apk --release
```

### iOS Build
```bash
flutter build ios --release
```

## Features by Role

### Admin Features
- Complete user management through ERPNext integration
- Access to all documents in the knowledge base
- Ability to upload and manage documents for all classes
- Monitor system usage and statistics
- AI chat access with full document context

### Instructor Features
- Upload documents for assigned classes and subjects
- Manage personal document library
- Access AI chat for teaching assistance
- View student engagement metrics

### Student Features
- Access documents for enrolled classes
- Interactive AI chat for learning assistance
- Document viewer with PDF support
- Subject-wise content organization

## Project Structure

```
lib/
├── config/           # App configuration and routing
├── models/           # Data models
├── services/         # Business logic and API services
├── screens/          # UI screens
│   ├── auth/        # Authentication screens
│   ├── admin/       # Admin-specific screens
│   ├── instructor/  # Instructor screens
│   ├── student/     # Student screens
│   └── shared/      # Common screens
├── providers/        # State management
└── widgets/          # Reusable UI components
```

## Configuration

### OpenRouter API
The application uses OpenRouter's LLaMA model. The API key is configured in:
```dart
lib/config/constants.dart
```

### ERPNext Integration
Configure your ERPNext instance URL and API credentials in the constants file.

## Testing

Run tests:
```bash
flutter test
```

Analyze code:
```bash
flutter analyze
```

## Deployment

### Web Deployment
1. Build the web version: `flutter build web`
2. Deploy the `build/web` folder to your web server
3. Configure CORS if needed for API access

### Mobile Deployment
Follow standard Flutter deployment procedures for:
- [Android deployment](https://docs.flutter.dev/deployment/android)
- [iOS deployment](https://docs.flutter.dev/deployment/ios)

## Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

This project is proprietary software owned by Innovorex.

## Support

For support, email support@innovorex.ai