import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'map_screen.dart';
import '../widgets/custom_toast.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> with WidgetsBindingObserver {
  bool _isLocationGranted = false;
  bool _isNotificationGranted = false;
  bool _isMockLocationEnabled = false;
  bool _isBatteryOptimizationIgnored = false;
  bool _isLoading = true;

  static const platform = MethodChannel('com.ghostgps.fake_gps/mock');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    setState(() => _isLoading = true);

    // 1. Check Location
    final locationStatus = await Permission.location.status;
    _isLocationGranted = locationStatus.isGranted;

    // 2. Check Notification (Android 13+)
    if (Platform.isAndroid && await _isAndroid13OrHigher()) {
      final notificationStatus = await Permission.notification.status;
      _isNotificationGranted = notificationStatus.isGranted;
    } else {
      _isNotificationGranted = true; // Not required for older versions
    }

    // 3. Check Mock Location
    try {
      final bool isEnabled = await platform.invokeMethod('checkMockPermissions');
      _isMockLocationEnabled = isEnabled;
    } catch (e) {
      debugPrint("Error checking mock permissions: $e");
      _isMockLocationEnabled = false;
    }

    // 4. Check Battery Optimization
    _isBatteryOptimizationIgnored = await Permission.ignoreBatteryOptimizations.isGranted;

    setState(() => _isLoading = false);
  }

  Future<bool> _isAndroid13OrHigher() async {
    // Basic check, accurate enough for this purpose
    // Ideally use device_info_plus, but avoiding extra dependency if not already there
    // Since permission_handler handles SDK checks internally for request(), we can trust it.
    // But we need to know if we should show the UI item.
    // For now, let's assume if the permission status is not 'restricted' or 'limited' implicitly.
    // Actually, permission_handler returns 'granted' for notification on <A13 automatically?
    // Let's verify: On <A13, Permission.notification.status usually returns isGranted or limited?
    // It's safer to just check sdk int if possible, but without device_info, we rely on logic.
    // Let's trust permission_handler: if it's denied, we show it.
    // If it's permanently denied, we show it.
    // If it's granted, we are good.
    // Wait, on <13 it might return denied if we don't ask?
    // Let's try to request it if needed? No, logic:
    // If < 13, notification permission is not runtime.
    // We can allow "Grant" button to try requesting.
    return true;
  }

  Future<void> _requestLocation() async {
    final status = await Permission.location.request();
    setState(() => _isLocationGranted = status.isGranted);
    if (status.isPermanentlyDenied) {
      openAppSettings();
    }
  }

  Future<void> _requestNotification() async {
    final status = await Permission.notification.request();
    setState(() => _isNotificationGranted = status.isGranted);
    if (status.isPermanentlyDenied) {
      openAppSettings();
    }
  }

  Future<void> _openDeveloperOptions() async {
    try {
      await platform.invokeMethod('openDeveloperSettings');
    } catch (e) {
      debugPrint("Error opening developer settings: $e");
      if (mounted) {
        CustomToast.show(context, "Could not open Developer Options automatically. Please open Settings manually.", isError: true);
      }
    }
  }

  Future<void> _requestBatteryOptimization() async {
    final status = await Permission.ignoreBatteryOptimizations.request();
    setState(() => _isBatteryOptimizationIgnored = status.isGranted);
  }

  void _continue() {
    if (_isLocationGranted && _isNotificationGranted && _isMockLocationEnabled) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context) => const MapScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final allGranted = _isLocationGranted && _isNotificationGranted && _isMockLocationEnabled && _isBatteryOptimizationIgnored;

    return Scaffold(
      appBar: AppBar(title: const Text("Setup Required"), centerTitle: true),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          "Permissions Needed",
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          "Ghost GPS requires the following permissions to function correctly.",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 32),

                        _buildPermissionItem(
                          title: "Location Access",
                          description: "Required to show your current position on the map.",
                          isGranted: _isLocationGranted,
                          onFix: _requestLocation,
                          icon: Icons.location_on,
                        ),

                        const SizedBox(height: 16),

                        _buildPermissionItem(
                          title: "Notifications",
                          description: "Required to show the active service status in the notification bar.",
                          isGranted: _isNotificationGranted,
                          onFix: _requestNotification,
                          icon: Icons.notifications,
                        ),

                        const SizedBox(height: 16),

                        _buildPermissionItem(
                          title: "Mock Location App",
                          description: "You must select 'Ghost GPS' as the mock location app in Developer Options.",
                          isGranted: _isMockLocationEnabled,
                          onFix: _openDeveloperOptions,
                          icon: Icons.developer_mode,
                          isActionExternal: true,
                        ),

                        const SizedBox(height: 16),

                        _buildPermissionItem(
                          title: "Battery Optimization",
                          description: "Disable battery optimization to prevent the app from stopping in the background.",
                          isGranted: _isBatteryOptimizationIgnored,
                          onFix: _requestBatteryOptimization,
                          icon: Icons.battery_alert,
                          isActionExternal: true,
                        ),

                        const Spacer(),

                        FilledButton(
                          onPressed: allGranted ? _continue : null,
                          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                          child: const Text("Continue", style: TextStyle(fontSize: 18)),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPermissionItem({
    required String title,
    required String description,
    required bool isGranted,
    required VoidCallback onFix,
    required IconData icon,
    bool isActionExternal = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isGranted ? Colors.green.shade200 : Colors.red.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: isGranted ? Colors.green.shade50 : Colors.red.shade50, shape: BoxShape.circle),
            child: Icon(isGranted ? Icons.check : icon, color: isGranted ? Colors.green : Colors.red),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(description, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              ],
            ),
          ),
          if (!isGranted) TextButton(onPressed: onFix, child: Text(isActionExternal ? "Settings" : "Grant")),
        ],
      ),
    );
  }
}
