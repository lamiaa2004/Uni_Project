import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:bubt_go/models/bus_model.dart';
import 'package:bubt_go/screens/driver_portal_screen.dart';
import 'package:bubt_go/screens/live_map_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref().child('buses');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFFF4F7FA),
              Color(0xFFEBF1F7),
              Color(0xFFE2EBF4),
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: StreamBuilder<DatabaseEvent>(
            stream: _dbRef.onValue,
            builder: (context, snapshot) {
              List<BusModel> activeBuses = [];

              if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                final Map<dynamic, dynamic> busesMap = 
                    snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                
                busesMap.forEach((key, value) {
                  final Map<dynamic, dynamic> busData = value as Map<dynamic, dynamic>;
                  
                  activeBuses.add(
                    BusModel(
                      id: busData['id']?.toString() ?? key.toString(),
                      name: busData['name']?.toString() ?? 'Unknown Bus',
                      routeDescription: busData['routeDescription']?.toString() ?? 'Route Info Unavailable',
                      isLive: busData['isLive'] ?? false,
                      latitude: (busData['latitude'] as num?)?.toDouble() ?? 0.0,
                      longitude: (busData['longitude'] as num?)?.toDouble() ?? 0.0,
                      speed: (busData['speed'] as num?)?.toDouble() ?? 0.0,
                      nextStop: busData['nextStop']?.toString() ?? 'On Route',
                      schedule: busData['schedule'] != null 
                          ? List<String>.from(busData['schedule'])
                          : <String>['Schedule N/A'],
                    ),
                  );
                });
              }

              if (activeBuses.isEmpty) {
                activeBuses = _getBackupBuses();
              }

              // Display buses in numeric order (Bus 01, 02, 03...) regardless of source order.
              activeBuses.sort(
                (a, b) => _busNumber(a.id).compareTo(_busNumber(b.id)),
              );

              return CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                    sliver: SliverToBoxAdapter(
                      child: _buildHeader(context),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        'Choose your ride',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              fontSize: 32,
                              color: const Color(0xFF0A2540),
                              letterSpacing: -0.5,
                            ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    sliver: SliverList.separated(
                      itemCount: activeBuses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (BuildContext context, int index) {
                        final BusModel bus = activeBuses[index];
                        return bus.isLive ? _LiveBusCard(bus: bus) : _OfflineBusCard(bus: bus);
                      },
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    Timer? holdTimer;

    return Listener(
      onPointerDown: (event) {
        holdTimer = Timer(const Duration(milliseconds: 500), () {
          _showDriverPasscodeSheet(context);
        });
      },
      onPointerUp: (event) => holdTimer?.cancel(),
      onPointerCancel: (event) => holdTimer?.cancel(),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        color: Colors.transparent, 
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/bubtgo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => SvgPicture.asset(
                    'assets/images/bubtgo.svg',
                    fit: BoxFit.contain,
                    placeholderBuilder: (context) => Container(
                      color: const Color(0xFF0A2540),
                      child: const Icon(Icons.directions_bus_rounded, size: 24, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: <Color>[Color(0xFF0A2540), Color(0xFF006699)],
              ).createShader(bounds),
              child: const Text(
                'BUBT Go',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDriverPasscodeSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: _DriverPasscodeSheet(onVerified: (String busId) {
            Navigator.of(ctx).pop(); 
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => DriverPortalScreen(busId: busId),
              ),
            );
          }),
        );
      },
    );
  }

  int _busNumber(String busId) => int.tryParse(busId.split('_').last) ?? 0;

  List<BusModel> _getBackupBuses() {
    return <BusModel>[
      BusModel(
        id: 'bus_01',
        name: 'Buriganga',
        routeDescription: 'Asadgat ➔ Shyamoli ➔ Mirpur 1 ➔ Rainkhola ➔ BUBT',
        isLive: false,
        latitude: 23.7808875,
        longitude: 90.2792371,
        speed: 0,
        nextStop: 'Mirpur 10',
        schedule: <String>['Towards Campus: 07:15 AM', 'Return: 05:00 PM'],
      ),
      BusModel(
        id: 'bus_05',
        name: 'Brahmaputra',
        routeDescription: 'Nabinagar ➔ Savar ➔ Aminbazar ➔ Gabtoli ➔ Mirpur 1 ➔ BUBT',
        isLive: false,
        latitude: 23.7908875,
        longitude: 90.3692371,
        speed: 0,
        nextStop: 'Savar Bus Stand',
        schedule: <String>['Towards Campus: 06:45 AM', 'Return: 05:00 PM'],
      ),
      BusModel(
        id: 'bus_02',
        name: 'Padma',
        routeDescription: 'Shyamoli ➔ Agargaon ➔ Kazipara ➔ Mirpur 10 ➔ Proshika ➔ BUBT',
        isLive: false,
        schedule: <String>['Towards Campus: 07:15 AM', 'Return: 04:30 PM'],
      ),
      BusModel(
        id: 'bus_04',
        name: 'Meghna',
        routeDescription: 'Mirpur 14 ➔ Mirpur 10 ➔ Mirpur 11 ➔ Proshika ➔ BUBT',
        isLive: false,
        schedule: <String>['Towards Campus: 07:20 AM', 'Return: 04:30 PM'],
      ),
      BusModel(
        id: 'bus_03',
        name: 'Jamuna',
        routeDescription: 'ECB Chattar ➔ Kalshi Bridge ➔ Mirpur 12 ➔ Duyaripara ➔ BUBT',
        isLive: false,
        schedule: <String>['Towards Campus: 07:40 AM', 'Return: 04:30 PM'],
      ),
    ];
  }
}

class _LiveBusCard extends StatelessWidget {
  const _LiveBusCard({required this.bus});
  final BusModel bus;

  @override
  Widget build(BuildContext context) {
    final List<String> stations = bus.routeDescription.split(' ➔ ');

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => LiveMapScreen(bus: bus),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF0A2540), Color(0xFF113860)],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0A2540).withValues(alpha: 0.2),
              blurRadius: 12,
              offset: const Offset(0, 6),
            )
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Bus ${bus.id.split('_').last} • ${bus.name}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.5)),
                    ),
                    child: const Row(
                      children: <Widget>[
                        _LivePulseIndicator(),
                        SizedBox(width: 6),
                        Text(
                          'Live',
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                bus.schedule.first.contains('Towards Campus') ? 'Direction: Towards Campus' : 'Direction: Returning',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 20),
              _HorizontalRoadTimeline(stations: stations),
              const SizedBox(height: 24),
              Row(
                children: <Widget>[
                  _InfoChip(icon: Icons.speed_rounded, label: '${bus.speed?.toStringAsFixed(0) ?? '0'} km/h'),
                  const SizedBox(width: 10),
                  _InfoChip(icon: Icons.near_me_rounded, label: bus.nextStop ?? 'On Route'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineBusCard extends StatelessWidget {
  const _OfflineBusCard({required this.bus});
  final BusModel bus;

  @override
  Widget build(BuildContext context) {
    final List<String> stations = bus.routeDescription.split(' ➔ ');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A2540).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bus ${bus.id.split('_').last} • ${bus.name}',
                        style: const TextStyle(
                          color: Color(0xFF0A2540),
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          for (int i = 0; i < bus.schedule.length; i++) ...<Widget>[
                            if (i > 0) const SizedBox(width: 8),
                            _ScheduleChip(entry: bus.schedule[i]),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A2540).withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Offline',
                    style: TextStyle(color: Color(0xFF0A2540), fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _HorizontalRoadTimeline(stations: stations, isOffline: true),
          ],
        ),
      ),
    );
  }
}

class _HorizontalRoadTimeline extends StatelessWidget {
  const _HorizontalRoadTimeline({required this.stations, this.isOffline = false});
  final List<String> stations;
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final Color roadColor = isOffline ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B);
    final Color markingColor = isOffline ? const Color(0xFF94A3B8) : const Color(0xFF67EEF5);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 0,
              left: 10,
              right: 10,
              child: Container(
                height: 20,
                decoration: BoxDecoration(
                  color: roadColor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 10,
              right: 10,
              height: 20,
              child: CustomPaint(
                painter: _CurvedRoadPainter(color: markingColor),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(stations.length, (index) {
                final bool isLast = index == stations.length - 1;
                return Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 10,
                        height: 20, 
                        alignment: Alignment.center,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: isLast
                                ? (isOffline ? const Color(0xFF0A2540) : const Color(0xFF10B981))
                                : markingColor,
                            shape: BoxShape.circle,
                            boxShadow: isOffline
                                ? null
                                : [
                                    BoxShadow(
                                      color: markingColor.withValues(alpha: 0.6),
                                      blurRadius: 6,
                                    )
                                  ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.0),
                        child: SizedBox(
                          width: double.infinity,
                          height: 14,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              stations[index],
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: TextStyle(
                                color: isOffline
                                    ? const Color(0xFF64748B)
                                    : (isLast ? const Color(0xFF67EEF5) : Colors.white.withValues(alpha: 0.9)),
                                fontSize: 9.5,
                                fontWeight: isLast ? FontWeight.bold : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

class _CurvedRoadPainter extends CustomPainter {
  _CurvedRoadPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final Path path = Path();
    double startX = 15;
    final double endX = size.width - 15;
    
    path.moveTo(startX, size.height / 2);
    while (startX < endX) {
      canvas.drawLine(
        Offset(startX, size.height / 2),
        Offset(startX + 6, size.height / 2),
        paint,
      );
      startX += 12; 
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LivePulseIndicator extends StatelessWidget {
  const _LivePulseIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Color(0xFF10B981),
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Small pill showing one schedule entry, e.g. "Towards Campus: 07:15 AM"
/// split into a label line and a time line.
class _ScheduleChip extends StatelessWidget {
  const _ScheduleChip({required this.entry});
  final String entry;

  @override
  Widget build(BuildContext context) {
    final List<String> parts = entry.split(': ');
    final String label = parts.first;
    final String time = parts.length > 1 ? parts[1] : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0A2540).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 9.5, fontWeight: FontWeight.w600),
          ),
          Text(
            time,
            style: const TextStyle(color: Color(0xFF0A2540), fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: const Color(0xFF67EEF5)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _DriverPasscodeSheet extends StatefulWidget {
  const _DriverPasscodeSheet({required this.onVerified});
  final void Function(String busId) onVerified;

  @override
  State<_DriverPasscodeSheet> createState() => _DriverPasscodeSheetState();
}

class _DriverPasscodeSheetState extends State<_DriverPasscodeSheet> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  final Map<String, String> _codeMap = const {
    '1010': 'bus_01',
    '2020': 'bus_02',
    '3030': 'bus_03',
    '4040': 'bus_04',
    '5050': 'bus_05',
  };

  void _verify() {
    final String code = _controller.text.trim();
    final String? busId = _codeMap[code];
    if (busId != null) {
      widget.onVerified(busId);
    } else {
      setState(() {
        _error = 'Incorrect passcode! Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              const Text(
                'Driver Login',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0A2540)),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Authorized BUBT drivers only',
            style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            maxLength: 4,
            obscureText: true,
            style: const TextStyle(fontSize: 18, letterSpacing: 8, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              hintText: 'Enter 4-digit PIN',
              hintStyle: const TextStyle(fontSize: 14, letterSpacing: 0, fontWeight: FontWeight.normal),
              errorText: _error,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: Color(0xFF0A2540), width: 2),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0A2540),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _verify,
              child: const Text('Verify Passcode', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}