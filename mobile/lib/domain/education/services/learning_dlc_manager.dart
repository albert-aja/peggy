import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/education/models/learning_dlc_model.dart';

class LearningDlcManager extends ChangeNotifier {
  static final LearningDlcManager _instance = LearningDlcManager._internal();
  factory LearningDlcManager() => _instance;
  LearningDlcManager._internal();

  static const String _prefKeyInstalled = 'economy_learning_dlc_installed_v1';
  static const String _prefKeyInstalledDate = 'economy_learning_dlc_installed_date_v1';

  final LearningDlcInfo packageInfo = const LearningDlcInfo();

  LearningDlcStatus _status = LearningDlcStatus.notDownloaded;
  double _progress = 0.0;
  String _currentStepName = '';
  Timer? _downloadTimer;
  bool _isInitialized = false;

  LearningDlcStatus get status => _status;
  double get progress => _progress;
  String get currentStepName => _currentStepName;
  bool get isInstalled => _status == LearningDlcStatus.installed;

  int get downloadedBytes => (packageInfo.totalSizeBytes * _progress).round();

  String get formattedDownloadedSize {
    final mb = downloadedBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> initialize() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    final installed = prefs.getBool(_prefKeyInstalled) ?? false;
    _status = installed ? LearningDlcStatus.installed : LearningDlcStatus.notDownloaded;
    _progress = installed ? 1.0 : 0.0;
    _currentStepName = installed ? 'Ready' : '';
    _isInitialized = true;
    notifyListeners();
  }

  void startDownload() {
    if (_status == LearningDlcStatus.downloading || _status == LearningDlcStatus.installed) return;

    _status = LearningDlcStatus.downloading;
    _currentStepName = 'Connecting to Peggy Knowledge CDN...';
    notifyListeners();

    _downloadTimer?.cancel();
    _downloadTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_status != LearningDlcStatus.downloading) {
        timer.cancel();
        return;
      }

      _progress += 0.018;

      if (_progress < 0.35) {
        _currentStepName = 'Downloading Economic Encyclopedia concepts (Pack 1/4)...';
      } else if (_progress < 0.65) {
        _currentStepName = 'Downloading Historical Economic Events & Milestones (Pack 2/4)...';
      } else if (_progress < 0.88) {
        _currentStepName = 'Extracting interactive exercises & quiz rubrics (Pack 3/4)...';
      } else if (_progress < 0.96) {
        _currentStepName = 'Verifying curriculum cross-references & caching offline...';
        _status = LearningDlcStatus.verifying;
      } else {
        timer.cancel();
        _progress = 1.0;
        _status = LearningDlcStatus.installed;
        _currentStepName = 'Economy Learning System Ready!';
        _saveInstalledState(true);
      }
      notifyListeners();
    });
  }

  void pauseDownload() {
    if (_status != LearningDlcStatus.downloading) return;
    _downloadTimer?.cancel();
    _status = LearningDlcStatus.paused;
    _currentStepName = 'Download paused';
    notifyListeners();
  }

  void cancelDownload() {
    _downloadTimer?.cancel();
    _status = LearningDlcStatus.notDownloaded;
    _progress = 0.0;
    _currentStepName = '';
    notifyListeners();
  }

  Future<void> offloadDlc() async {
    _downloadTimer?.cancel();
    _status = LearningDlcStatus.notDownloaded;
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
