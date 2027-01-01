import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Store & offline platform configuration guards', () {
    test('main AndroidManifest has no INTERNET permission and required gallery permissions', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();

      expect(manifest, isNot(contains('android.permission.INTERNET')));
      expect(manifest, contains('android.permission.READ_MEDIA_IMAGES'));
      expect(
        manifest,
        contains('android.permission.READ_MEDIA_VISUAL_USER_SELECTED'),
      );
      expect(manifest, contains('android.permission.READ_EXTERNAL_STORAGE'));
      expect(manifest, contains('android:maxSdkVersion="32"'));
      expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    });

    test('release AndroidManifest strips transitive INTERNET permission', () {
      final releaseManifest = File(
        'android/app/src/release/AndroidManifest.xml',
      ).readAsStringSync();
      expect(releaseManifest, contains('android.permission.INTERNET'));
      expect(releaseManifest, contains('tools:node="remove"'));
    });

    test(
      'iOS Info.plist and Podfile enforce iOS 15.5+ and privacy strings',
      () {
        final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
        final podfile = File('ios/Podfile').readAsStringSync();
        final pbxproj = File('ios/Runner.xcodeproj/project.pbxproj')
            .readAsStringSync();

        expect(infoPlist, contains('NSPhotoLibraryUsageDescription'));
        expect(
          infoPlist,
          contains('Ditchy scans only your Screenshots album 100% on-device'),
        );
        expect(
          infoPlist,
          contains('NSCalendarsWriteOnlyAccessUsageDescription'),
        );
        expect(podfile, contains("platform :ios, '15.5'"));
        expect(pbxproj, contains('IPHONEOS_DEPLOYMENT_TARGET = 15.5;'));
        expect(pbxproj, isNot(contains('IPHONEOS_DEPLOYMENT_TARGET = 15.0;')));
      },
    );

    test('bundled Plus Jakarta Sans offline font assets exist', () {
      const expectedFonts = <String>[
        'assets/fonts/PlusJakartaSans-Regular.ttf',
        'assets/fonts/PlusJakartaSans-Medium.ttf',
        'assets/fonts/PlusJakartaSans-SemiBold.ttf',
        'assets/fonts/PlusJakartaSans-Bold.ttf',
        'assets/fonts/PlusJakartaSans-ExtraBold.ttf',
      ];
      for (final path in expectedFonts) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: 'Missing font asset $path');
        expect(file.lengthSync(), greaterThan(10000));
      }
    });

    test('bundled 4-state gecko mascot assets and branding icons exist', () {
      const expectedMascots = <String>[
        'assets/branding/mascot/ditchy_peeking.png',
        'assets/branding/mascot/ditchy_tossing.png',
        'assets/branding/mascot/ditchy_pinned.png',
        'assets/branding/mascot/ditchy_chilling.png',
      ];
      for (final path in expectedMascots) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: 'Missing mascot asset $path');
        expect(file.lengthSync(), greaterThan(5000));
      }

      // Android adaptive, monochrome, notification, and Obsidian splash resources.
      final adaptiveXml = File(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      ).readAsStringSync();
      expect(adaptiveXml, contains('@color/ic_launcher_background'));
      expect(adaptiveXml, contains('@mipmap/ic_launcher_foreground'));
      expect(adaptiveXml, contains('@drawable/ic_launcher_monochrome'));

      final colorsXml = File(
        'android/app/src/main/res/values/colors.xml',
      ).readAsStringSync();
      expect(colorsXml, contains('#0F1115'));

      expect(
        File('android/app/src/main/res/drawable/ic_stat_ditchy.xml').existsSync(),
        isTrue,
      );
      expect(
        File('android/app/src/main/res/drawable/ic_launcher_monochrome.xml')
            .existsSync(),
        isTrue,
      );

      final v31Styles = File(
        'android/app/src/main/res/values-v31/styles.xml',
      ).readAsStringSync();
      expect(v31Styles, contains('android:windowSplashScreenBackground'));
      expect(v31Styles, contains('android:windowSplashScreenAnimatedIcon'));

      // iOS AppIcon (including dark/tinted variants) and Obsidian LaunchScreen.
      final appIconJson = File(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json',
      ).readAsStringSync();
      expect(appIconJson, contains('Icon-App-1024x1024@1x.png'));
      expect(appIconJson, contains('Icon-App-1024x1024-dark@1x.png'));
      expect(appIconJson, contains('Icon-App-1024x1024-tinted@1x.png'));
      expect(
        File(
          'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024-tinted@1x.png',
        ).existsSync(),
        isTrue,
      );

      final launchStoryboard = File(
        'ios/Runner/Base.lproj/LaunchScreen.storyboard',
      ).readAsStringSync();
      expect(launchStoryboard, contains('0.058823529411764705'));
      expect(
        launchStoryboard,
        isNot(contains('red="1" green="1" blue="1"')),
      );
    });

    test('release signing, R8 shrinking, notification receivers, and iOS PrivacyInfo are configured', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
      expect(
        manifest,
        contains(
          'com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver',
        ),
      );
      expect(
        manifest,
        contains(
          'com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver',
        ),
      );

      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('rootProject.file("key.properties")'));
      expect(gradle, contains('isMinifyEnabled = true'));
      expect(gradle, contains('isShrinkResources = true'));
      expect(gradle, contains('proguard-rules.pro'));

      final proguard = File('android/app/proguard-rules.pro').readAsStringSync();
      expect(proguard, contains('com.google.mlkit.vision.text.chinese'));
      expect(proguard, contains('com.dexterous.flutterlocalnotifications'));

      final keepXml = File(
        'android/app/src/main/res/raw/keep.xml',
      ).readAsStringSync();
      expect(keepXml, contains('@drawable/ic_stat_ditchy'));

      final gitignore = File('.gitignore').readAsStringSync();
      expect(gitignore, contains('android/key.properties'));
      expect(gitignore, contains('*.jks'));

      final privacyInfo = File(
        'ios/Runner/PrivacyInfo.xcprivacy',
      ).readAsStringSync();
      expect(privacyInfo, contains('NSPrivacyTracking'));
      expect(privacyInfo, contains('NSPrivacyAccessedAPICategoryUserDefaults'));
      expect(privacyInfo, contains('NSPrivacyAccessedAPICategoryFileTimestamp'));

      final pbxproj = File(
        'ios/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();
      expect(pbxproj, contains('PrivacyInfo.xcprivacy in Resources'));

      final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(infoPlist, contains('ITSAppUsesNonExemptEncryption'));

      final appDelegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
      expect(
        appDelegate,
        contains('UNUserNotificationCenter.current().delegate = self'),
      );
    });
  });
}
