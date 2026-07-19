# Kavach (कवच) — AI-Powered SOS Emergency Detection System

An intelligent personal safety application that uses AI to detect distress keywords and sounds, automatically triggering emergency alerts with location tracking, SMS, siren, and audio recording.

## 🌟 Features

- **🎤 Continuous Voice Monitoring** - Listens for distress keywords in Hindi and English
- **🤖 AI-Powered Verification** - Uses Gemini AI to verify genuine distress situations
- **📱 Emergency SOS System** - Sends SMS with GPS location to up to 5 emergency contacts
- **🚨 Loud Siren** - Plays alarm siren (bypasses silent/DND mode)
- **🎙️ Audio Recording** - Records 10 minutes of audio evidence
- **📍 Live GPS Tracking** - Updates location every 10 seconds during emergency
- **🔒 Screen Lock** - Prevents attacker from stopping the SOS
- **🔄 Background Operation** - Continues working even when app is closed
- **🔁 Boot Persistence** - Auto-starts after device reboot

## 📋 Prerequisites

- Flutter SDK (3.3.0 or higher)
- Android Studio / Xcode
- Dart SDK
- Android Device (API 21+) or iOS Device (iOS 12+)
- Gemini API Key (free tier available)

## 🚀 Setup Instructions

### 1. Clone the Repository

```bash
git clone <repository-url>
cd mobile_app
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Configure API Keys

**IMPORTANT:** Never commit API keys to version control!

```bash
# Copy the example configuration file
cp lib/config/app_config.example.dart lib/config/app_config.dart

# Edit the file and add your API keys
nano lib/config/app_config.dart
```

Required API Keys:
- **Gemini API Key**: Get free at [Google AI Studio](https://aistudio.google.com/app/apikey)
- **Server API Key**: Generate with Node.js:
  ```bash
  node -e "console.log(require('crypto').randomBytes(24).toString('hex'))"
  ```

### 4. Backend Server Setup (Optional)

Deploy the Node.js backend to track SOS events:

```bash
cd backend
npm install
# Set environment variables:
# API_KEY=<your-server-api-key>
# PORT=8080
npm start
```

Update `serverBaseUrl` in `app_config.dart` with your deployed URL.

### 5. Run the App

```bash
# For Android
flutter run

# For iOS
flutter run -d ios

# For release build
flutter build apk --release
flutter build ios --release
```

## 📱 Permissions

The app requires the following permissions:

### Android:
- 🎤 **RECORD_AUDIO** - Voice monitoring and audio recording
- 📍 **LOCATION** - GPS tracking during emergency
- 📱 **SEND_SMS** - Send emergency alerts
- 🔔 **NOTIFICATIONS** - Alert notifications
- 🔋 **WAKE_LOCK** - Background operation

### iOS:
- 🎤 **Microphone** - Voice monitoring
- 📍 **Location** - GPS tracking
- 🗣️ **Speech Recognition** - Voice keyword detection

## 🏗️ Project Structure

```
mobile_app/
├── android/           # Android native code
├── ios/              # iOS native code  
├── lib/
│   ├── config/       # Configuration files
│   ├── providers/    # Riverpod state management
│   ├── screens/      # UI screens
│   ├── services/     # Business logic services
│   ├── widgets/      # Reusable UI components
│   └── utils/        # Utility functions
├── assets/
│   ├── models/       # TFLite AI models
│   └── sounds/       # Audio files (siren)
└── test/             # Unit tests
```

## 🔧 Key Services

- **AIService** - TFLite models for wake word and distress detection
- **SOSService** - Handles emergency alerts, SMS, and server communication
- **KavachListener** - Orchestrates protection mode and SOS flow
- **RecordingService** - Audio evidence recording
- **SirenService** - Alarm siren playback
- **VerificationService** - Gemini AI distress verification

## 🛡️ Security Notes

1. **API Keys**: Never commit `app_config.dart` to version control
2. **Production**: Use environment variables or secure storage for keys
3. **SSL Pinning**: Consider implementing for production
4. **Data Privacy**: Audio recordings stored locally, GPS shared only during SOS

## 🧪 Testing

```bash
# Run unit tests
flutter test

# Run integration tests
flutter test integration_test/

# Code analysis
flutter analyze
```

## 📝 Configuration

Edit `lib/config/app_config.dart` to customize:

- Recording duration
- Siren play count
- Countdown seconds
- Maximum emergency contacts
- Live tracking interval

## 🐛 Known Issues

1. **iOS SMS Limitation**: iOS doesn't support background SMS. Opens compose screen instead.
2. **Battery Usage**: Continuous voice monitoring may impact battery life.
3. **Model Size**: TFLite models are ~20MB total.

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For issues and questions:
- Create an issue on GitHub
- Check [CODE_REVIEW_REPORT.md](CODE_REVIEW_REPORT.md) for detailed code review

## 📚 Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Gemini API Docs](https://ai.google.dev/docs)
- [TFLite Flutter](https://pub.dev/packages/tflite_flutter)
- [Riverpod State Management](https://riverpod.dev/)

## 🙏 Acknowledgments

- Google Gemini AI for distress verification
- TensorFlow Lite for on-device AI inference
- Flutter team for the amazing framework

---

**⚠️ Safety Disclaimer:** This app is designed as a personal safety tool but should not be relied upon as the sole means of emergency assistance. Always call local emergency services (911, 112, etc.) when in immediate danger.

**Made with ❤️ for personal safety**
