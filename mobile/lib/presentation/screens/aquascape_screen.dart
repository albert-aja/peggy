import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/services/aquascape_dlc_manager.dart';
import 'package:peggy/domain/aquascape/services/aquascape_storage.dart';
import 'package:peggy/presentation/screens/aquascape/aquascape_dlc_screen.dart';
import 'package:peggy/presentation/screens/aquascape/aquascape_main_screen.dart';

class AquascapeScreen extends StatefulWidget {
  const AquascapeScreen({super.key});

  @override
  State<AquascapeScreen> createState() => _AquascapeScreenState();
}

class _AquascapeScreenState extends State<AquascapeScreen> {
  bool _isLoading = true;
  bool _forceShowDlcManager = false;

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    await AquascapeDlcManager().initialize();
    await AquascapeStorage().initialize();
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
        backgroundColor: Color(0xFF0A1118),
        body: Center(
          child: CircularProgressIndicator(color: Colors.tealAccent),
        ),
      );
    }

    return ListenableBuilder(
      listenable: AquascapeDlcManager(),
      builder: (context, _) {
        final dlc = AquascapeDlcManager();

        if (!dlc.isInstalled || _forceShowDlcManager) {
          return AquascapeDlcScreen(
            onLaunchAquascape: () {
              setState(() {
                _forceShowDlcManager = false;
              });
            },
          );
        }

        return AquascapeMainScreen(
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
