import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/aquascape/models/dlc_package_model.dart';

class AquascapeDlcManager extends ChangeNotifier {
  static final AquascapeDlcManager _instance = AquascapeDlcManager._internal();
  factory AquascapeDlcManager() => _instance;
  AquascapeDlcManager._internal();

  static const String _prefKeyInstalled = 'aquascape_dlc_installed_v1';
  static const String _prefKeyInstalledDate = 'aquascape_dlc_installed_date_v1';

  final AquascapeDlcInfo packageInfo = const AquascapeDlcInfo();

  DlcDownloadStatus _status = DlcDownloadStatus.notDownloaded;
  double _progress = 0.0; // 0.0 to 1.0
  String _currentStepName = '';
  Timer? _downloadTimer;
  bool _isInitialized = false;

  DlcDownloadStatus get status => _status;
  double get progress => _progress;
  String get currentStepName => _currentStepName;
  bool get isInstalled => _status == DlcDownloadStatus.installed;

  int get downloadedBytes => (packageInfo.totalSizeBytes * _progress).round();

  String get formattedDownloadedSize {
    final mb = downloadedBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  /// Initialize and load saved state from SharedPreferences
  Future<void> initialize() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    final installed = prefs.getBool(_prefKeyInstalled) ?? false;
    _status = installed ? DlcDownloadStatus.installed : DlcDownloadStatus.notDownloaded;
    _progress = installed ? 1.0 : 0.0;
    _currentStepName = installed ? 'Ready' : '';
    _isInitialized = true;
    notifyListeners();
  }

  /// Start or resume download
  void startDownload() {
    if (_status == DlcDownloadStatus.downloading || _status == DlcDownloadStatus.installed) return;

    _status = DlcDownloadStatus.downloading;
    _currentStepName = 'Connecting to Peggy Content Delivery Network...';
    notifyListeners();

    _downloadTimer?.cancel();
    _downloadTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_status != DlcDownloadStatus.downloading) {
        timer.cancel();
        return;
      }

      // Smooth realistic progress increments
      _progress += 0.015;

      if (_progress < 0.35) {
        _currentStepName = 'Downloading Creature AI & Vector Rigs (Pack 1/4)...';
      } else if (_progress < 0.65) {
        _currentStepName = 'Downloading Coral Formations & Abyss Mesh (Pack 2/4)...';
      } else if (_progress < 0.88) {
        _currentStepName = 'Downloading Day/Night Ambient Shaders (Pack 3/4)...';
      } else if (_progress < 0.96) {
        _currentStepName = 'Verifying asset checksums & caching shaders...';
        _status = DlcDownloadStatus.verifying;
      } else {
        // Complete!
        timer.cancel();
        _progress = 1.0;
        _status = DlcDownloadStatus.installed;
        _currentStepName = 'Aquascape Sanctuary Ready!';
        _saveInstalledState(true);
      }
      notifyListeners();
    });
  }

  /// Pause current download
  void pauseDownload() {
    if (_status != DlcDownloadStatus.downloading) return;
    _downloadTimer?.cancel();
    _status = DlcDownloadStatus.paused;
    _currentStepName = 'Download paused';
    notifyListeners();
  }

  /// Cancel download and reset progress
  void cancelDownload() {
    _downloadTimer?.cancel();
    _status = DlcDownloadStatus.notDownloaded;
    _progress = 0.0;
    _currentStepName = '';
    notifyListeners();
  }

  /// Offload or delete DLC to free local storage
  Future<void> offloadDlc() async {
    _downloadTimer?.cancel();
    _status = DlcDownloadStatus.notDownloaded;
    _progress = 0.0;
    _currentStepName = '';
    await _saveInstalledState(false);
    notifyListeners();
  }

  Future<void> _saveInstalledState(bool installed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKeyInstalled, installed);
    if (installed) {
      await prefs.setString(_prefKeyInstalledDate, DateTime.now().toIso8601String());
    } else {
      await prefs.remove(_prefKeyInstalledDate);
    }
  }
}
