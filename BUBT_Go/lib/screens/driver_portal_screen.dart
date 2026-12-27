import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bubt_go/firebase_options.dart';
import 'package:bubt_go/screens/home_screen.dart';

const String _kActiveBusIdKey = 'bubt_go.active_bus_id';

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(GPSForegroundTaskHandler());
}

class GPSForegroundTaskHandler extends TaskHandler {
  StreamSubscription<Position>? _streamSubscription;
  DatabaseReference? _busRef;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

    final prefs = await SharedPreferences.getInstance();
    final busId = prefs.getString(_kActiveBusIdKey);

    if (busId == null || busId.isEmpty) {
      await FlutterForegroundTask.updateService(
        notificationTitle: 'BUBT Go Tracking',
        notificationText: 'No active bus selected',
      );
      await FlutterForegroundTask.stopService();
      return;
    }

    _busRef = FirebaseDatabase.instance.ref().child('buses').child(busId);

    await _busRef!.update({'isLive': true});

    _streamSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 5,
      ),
    ).listen((Position position) async {
      if (_busRef == null) {
        return;
      }

      await _busRef!.update({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'speed': double.parse((position.speed * 3.6).toStringAsFixed(1)),
      });

      await FlutterForegroundTask.updateService(
        notificationTitle: 'BUBT Go Tracking',
        notificationText: 'Speed: ${((position.speed * 3.6)).toStringAsFixed(1)} km/h',
      );
    });
  }

  @override
  Future<void> onRepeatEvent(DateTime timestamp) async {}

  @override
  Future<void> onDestroy(DateTime timestamp) async {
    await _streamSubscription?.cancel();
    _streamSubscription = null;

    try {
      final prefs = await SharedPreferences.getInstance();
      final busId = prefs.getString(_kActiveBusIdKey);
      if (busId != null && busId.isNotEmpty) {
        await FirebaseDatabase.instance.ref().child('buses').child(busId).update({
          'isLive': false,
          'speed': 0,
        });
      }
      await prefs.remove(_kActiveBusIdKey);
    } catch (_) {}
  }
}

class DriverPortalScreen extends StatefulWidget {
  const DriverPortalScreen({super.key, required this.busId});
  final String busId;

  @override
  State<DriverPortalScreen> createState() => _DriverPortalScreenState();
}

class _DriverPortalScreenState extends State<DriverPortalScreen> {
  bool _isTripActive = false;
  late final DatabaseReference _busRef;

  @override
  void initState() {
    super.initState();
    _busRef = FirebaseDatabase.instance.ref().child('buses').child(widget.busId);
    _initForegroundTask();
    _checkInitialTripStatus();
  }

  void _initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'bubt_go_foreground',
        channelName: 'BUBT Go Tracking',
        channelDescription: 'Broadcasting location to students',
        channelImportance: NotificationChannelImportance.HIGH,
        priority: NotificationPriority.HIGH,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  void _checkInitialTripStatus() async {
    final snapshot = await _busRef.child('isLive').get();
    if (snapshot.exists && snapshot.value is bool) {
      final bool live = snapshot.value as bool;
      final bool serviceRunning = await FlutterForegroundTask.isRunningService;
      setState(() {
        _isTripActive = live && serviceRunning;
      });
    }
  }

  Future<void> _stopForegroundService() async {
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }

  Future<void> _toggleTrip() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showSnackBar('Enable GPS Services');
        return;
      }

      final LocationPermission permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        _showSnackBar('Location permission denied');
        return;
      }

      if (await FlutterForegroundTask.isRunningService) {
        await _busRef.update({'isLive': false, 'speed': 0});
        await _stopForegroundService();
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_kActiveBusIdKey);
        setState(() {
          _isTripActive = false;
        });
        return;
      }

      await _stopForegroundService();
      await Future<void>.delayed(const Duration(milliseconds: 300));

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kActiveBusIdKey, widget.busId);
      await _busRef.update({'isLive': true, 'speed': 0});

      await FlutterForegroundTask.startService(
        notificationTitle: 'BUBT Go is Broadcasting',
        notificationText: 'Live location active',
        callback: startCallback,
      );
      setState(() {
        _isTripActive = true;
      });
    } catch (e) {
      _showSnackBar('Error: $e');
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final String busNum = widget.busId.split('_').last;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(flex: 3),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0A2540).withValues(alpha: 0.03),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          )
                        ],
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.verified_user_rounded, size: 54, color: Color(0xFF10B981)),
                          const SizedBox(height: 16),
                          Text(
                            'Bus $busNum Activated',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0A2540)),
                          ),
                          const Text(
                            'GPS Hardware Synchronized',
                            style: TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(flex: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 160,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isTripActive ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                        ),
                        onPressed: _toggleTrip,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_isTripActive ? Icons.portable_wifi_off_rounded : Icons.sensors_rounded, size: 42),
                            const SizedBox(height: 12),
                            Text(
                              _isTripActive ? 'END TRIP' : 'START TRIP',
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _isTripActive ? 'Broadcasting live...' : 'Device offline',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _isTripActive ? const Color(0xFFEF4444) : const Color(0xFF64748B),
                      ),
                    ),
                    const Spacer(flex: 3),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.logout_rounded, color: Color(0xFF0A2540), size: 28),
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => const HomeScreen()),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}