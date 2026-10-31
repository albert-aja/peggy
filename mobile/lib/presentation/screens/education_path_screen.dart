import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/domain/education/services/learning_dlc_manager.dart';
import 'package:peggy/domain/education/services/learning_progress_service.dart';
import 'package:peggy/presentation/screens/education/economy_learning_hub_screen.dart';
import 'package:peggy/presentation/screens/education/learning_dlc_screen.dart';

class EducationPathScreen extends StatefulWidget {
  const EducationPathScreen({super.key});

  @override
  State<EducationPathScreen> createState() => _EducationPathScreenState();
}

class _EducationPathScreenState extends State<EducationPathScreen> {
  bool _isLoading = true;
  bool _forceShowDlcManager = false;

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    await LearningDlcManager().initialize();
    await LearningProgressService().initialize();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.surfaceSoft,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryNavy),
        ),
      );
    }

    return ListenableBuilder(
      listenable: LearningDlcManager(),
      builder: (context, _) {
        final dlc = LearningDlcManager();

        if (!dlc.isInstalled || _forceShowDlcManager) {
          return LearningDlcScreen(
            onLaunchLearning: () {
              setState(() {
                _forceShowDlcManager = false;
              });
            },
          );
        }

        return EconomyLearningHubScreen(
          onOpenDlcManager: () {
            setState(() {
              _forceShowDlcManager = true;
            });
          },
        );
      },
    );
  }
}