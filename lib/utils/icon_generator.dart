
// Generate your app icon with this
void generateAppIcon() {
  // This is a helper to generate the Unimates icon
  // The icon should be:
  // - A purple square with rounded corners
  // - School icon (Icons.school) in white
  // - Size: 1024x1024px (for web generation)

  // To properly set app icons, follow these steps:

  // OPTION 1: Using flutter_launcher_icons package
  // 1. Add to pubspec.yaml dev_dependencies:
  //    flutter_launcher_icons: ^0.13.1
  //
  // 2. Add to pubspec.yaml after version:
  //    flutter_icons:
  //      android: "launcher_icon"
  //      ios: true
  //      image_path: "assets/icon/icon.png"
  //
  // 3. Create assets/icon/icon.png (1024x1024)
  // 4. Run: flutter pub get
  //         flutter pub run flutter_launcher_icons

  // OPTION 2: Manual setup
  // Android: Place icon.png in android/app/src/main/res/mipmap-xxxhdpi/
  // iOS: Use Xcode to set AppIcon in Assets.xcassets
}
