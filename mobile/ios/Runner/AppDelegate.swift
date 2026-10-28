import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    excludeLocalStoresFromBackup()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func excludeLocalStoresFromBackup() {
    let manager = FileManager.default
    // sqflite stores peggy_local.db in Documents on iOS; preferences live in
    // Library/Preferences/<bundle-id>.plist. Exclude parents for WAL/SHM and
    // replacement files too. Application Support covers future store moves.
    let directories: [URL] = [
      manager.urls(for: .documentDirectory, in: .userDomainMask).first!,
      manager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!,
      manager.urls(for: .libraryDirectory, in: .userDomainMask).first!
        .appendingPathComponent("Preferences", isDirectory: true)
    ]
    for var directory in directories {
      do {
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
      } catch {
        // Never print database paths or preference contents.
        NSLog("Peggy local-store backup exclusion could not be applied")
      }
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
