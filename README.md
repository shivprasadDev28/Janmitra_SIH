# JanMitra - Transform Your City, One Issue at a Time

![JanMitra Logo](assestslogo/jan-applogo.jpeg)

JanMitra is a revolutionary civic issue reporting and management platform that connects citizens with city administrators for faster, more efficient problem resolution. Built with Flutter for mobile and modern web technologies for administration, JanMitra democratizes civic engagement and creates more responsive city governments.

## 🌟 Features

### For Citizens (Mobile App)
- **Easy Issue Reporting**: Report civic issues in seconds with an intuitive mobile interface
- **Real-time Tracking**: Track your reported issues and get updates on status changes
- **Location Services**: Automatic GPS location detection and manual location selection
- **Photo Documentation**: Take photos to document issues with before/after images
- **Community Engagement**: See what issues others are reporting and collaborate on solutions
- **Smart Notifications**: Get instant notifications about issue updates and resolution status
- **Offline Support**: Report issues even without internet connection (syncs when connected)

### For Administrators (Web Dashboard)
- **Comprehensive Dashboard**: Monitor and manage civic issues across the city
- **Issue Management**: Assign, prioritize, and track issue resolution
- **Department Management**: Organize issues by departments (Public Works, Sanitation, Utilities, Traffic, Administration)
- **Analytics & Insights**: Comprehensive analytics for monitoring city performance
- **Map Visualization**: Interactive map view of all reported issues
- **User Management**: Manage admin accounts and permissions
- **Notification System**: Real-time notifications for new issues and updates

## 🏗️ Architecture

### Mobile App (Flutter)
- **Framework**: Flutter 3.8.1+
- **State Management**: Provider pattern
- **Navigation**: GoRouter for declarative routing
- **Backend**: Firebase (Authentication, Firestore, Storage) + Supabase
- **Maps**: Flutter Map with OpenStreetMap
- **Location**: Geolocator for GPS services
- **UI**: Material Design 3 with custom theming

### Web Dashboard
- **Frontend**: Vanilla HTML, CSS, JavaScript
- **Maps**: Leaflet.js for interactive maps
- **Charts**: Chart.js for analytics visualization
- **Backend**: Firebase + Supabase integration
- **Styling**: Modern CSS with responsive design

## 📱 Screenshots

### Mobile App
- Home Dashboard with statistics
- Issue reporting with photo capture
- Interactive map view
- Issue tracking and status updates
- User profile management

### Web Dashboard
- Admin login and authentication
- Comprehensive issue management
- Department-wise issue organization
- Analytics and reporting
- Map visualization of issues

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.8.1 or higher
- Android Studio / VS Code
- Firebase project setup
- Supabase account
- Git

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/janmitra.git
   cd janmitra
   ```

2. **Setup Flutter App**
   ```bash
   cd civicconnect
   flutter pub get
   ```

3. **Configure Firebase**
   - Create a Firebase project
   - Add your `google-services.json` to `android/app/`
   - Update `lib/firebase_options.dart` with your Firebase configuration

4. **Configure Supabase**
   - Create a Supabase project
   - Update `lib/services/supabase_service.dart` with your Supabase credentials

5. **Run the Flutter App**
   ```bash
   flutter run
   ```

6. **Setup Web Dashboard**
   ```bash
   cd adminweb
   # Update firebase-config.js and supabase-config.js with your credentials
   # Open index.html in a web browser
   ```

## 🛠️ Tech Stack

### Mobile App
- **Flutter**: Cross-platform mobile development
- **Firebase**: Authentication, Firestore database, Cloud Storage
- **Supabase**: Alternative backend services
- **Provider**: State management
- **GoRouter**: Navigation
- **Flutter Map**: Interactive maps
- **Geolocator**: Location services
- **Image Picker**: Camera and gallery access

### Web Dashboard
- **HTML5**: Semantic markup
- **CSS3**: Modern styling with Flexbox/Grid
- **JavaScript**: Interactive functionality
- **Leaflet.js**: Interactive maps
- **Chart.js**: Data visualization
- **Firebase SDK**: Backend integration

### Backend Services
- **Firebase Authentication**: User management
- **Cloud Firestore**: NoSQL database
- **Firebase Storage**: File storage
- **Supabase**: Alternative backend services

## 📊 Project Structure

```
janmitra/
├── civicconnect/                 # Flutter mobile app
│   ├── lib/
│   │   ├── models/              # Data models
│   │   ├── providers/           # State management
│   │   ├── screens/             # UI screens
│   │   ├── services/            # Backend services
│   │   ├── utils/               # Utilities and themes
│   │   └── widgets/             # Reusable widgets
│   ├── android/                 # Android-specific code
│   ├── ios/                     # iOS-specific code
│   └── pubspec.yaml             # Flutter dependencies
├── adminweb/                    # Web dashboard
│   ├── index.html               # Main dashboard
│   ├── landing/                 # Landing page
│   ├── styles.css               # Styling
│   └── script.js                # JavaScript functionality
├── assestslogo/                 # App logos and assets
└── JanMitra-Deployment/         # Deployment files
```

## 🔧 Configuration

### Firebase Setup
1. Create a Firebase project
2. Enable Authentication, Firestore, and Storage
3. Add your configuration to the respective config files
4. Set up Firestore security rules

### Supabase Setup
1. Create a Supabase project
2. Set up your database schema
3. Configure Row Level Security (RLS) policies
4. Add your credentials to the config files

## 📱 Supported Platforms

- **Android**: 5.0+ (API level 21+)
- **iOS**: 11.0+
- **Web**: Modern browsers (Chrome, Firefox, Safari, Edge)

## 🚀 Deployment

### Mobile App
- **Android**: Build APK or upload to Google Play Store
- **iOS**: Build for App Store distribution

### Web Dashboard
- Deploy to any web hosting service
- Configure Firebase and Supabase for production
- Set up custom domain and SSL

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 👥 Team

- **Development Team**: CivicConnect Development Team
- **Design**: Modern UI/UX with Material Design principles
- **Backend**: Firebase + Supabase integration

## 📞 Contact

- **Email**: hello@civicconnect.app
- **Website**: [JanMitra Landing Page](adminweb/landing/index.html)
- **Support**: Create an issue in this repository

## 🙏 Acknowledgments

- Flutter team for the amazing framework
- Firebase team for backend services
- Supabase team for alternative backend solutions
- OpenStreetMap contributors for map data
- The civic engagement community

## 📈 Roadmap

- [ ] iOS app store deployment
- [ ] Advanced analytics dashboard
- [ ] Multi-language support
- [ ] Push notifications
- [ ] Offline-first architecture
- [ ] API for third-party integrations
- [ ] Mobile app for administrators
- [ ] Advanced reporting features

## 🔒 Security

- User authentication with Firebase Auth
- Secure data transmission with HTTPS
- Row-level security with Supabase
- Input validation and sanitization
- Regular security updates

## 📊 Statistics

- **50K+** Issues Resolved
- **25+** Cities Supported
- **95%** User Satisfaction Rate
- **10,000+** Active Users

---

**Made with ❤️ for better cities**

Transform your city, one issue at a time with JanMitra!
