class BusModel {
  const BusModel({
    required this.id,
    required this.name,
    required this.routeDescription,
    required this.isLive,
    required this.schedule,
    this.latitude,
    this.longitude,
    this.speed,
    this.nextStop,
  });

  final String id;
  final String name;
  final String routeDescription;
  final bool isLive;
  final double? latitude;
  final double? longitude;
  final double? speed;
  final String? nextStop;
  final List<String> schedule;

  BusModel copyWith({
    String? id,
    String? name,
    String? routeDescription,
    bool? isLive,
    double? latitude,
    double? longitude,
    double? speed,
    String? nextStop,
    List<String>? schedule,
  }) {
    return BusModel(
      id: id ?? this.id,
      name: name ?? this.name,
      routeDescription: routeDescription ?? this.routeDescription,
      isLive: isLive ?? this.isLive,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      speed: speed ?? this.speed,
      nextStop: nextStop ?? this.nextStop,
      schedule: schedule ?? this.schedule,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'routeDescription': routeDescription,
      'isLive': isLive,
      'latitude': latitude,
      'longitude': longitude,
      'speed': speed,
      'nextStop': nextStop,
      'schedule': schedule,
    };
  }

  factory BusModel.fromMap(Map<dynamic, dynamic> map) {
    final List<String> parsedSchedule = _parseSchedule(map['schedule']);

    return BusModel(
      id: _asString(map['id']),
      name: _asString(map['name']),
      routeDescription: _asString(map['routeDescription']),
      isLive: _asBool(map['isLive']),
      latitude: _asNullableDouble(map['latitude']),
      longitude: _asNullableDouble(map['longitude']),
      speed: _asNullableDouble(map['speed']),
      nextStop: _asNullableString(map['nextStop']),
      schedule: parsedSchedule,
    );
  }

  factory BusModel.fromJson(Map<String, dynamic> json) {
    return BusModel.fromMap(json);
  }

  Map<String, dynamic> toJson() => toMap();

  static String _asString(dynamic value) {
    return value?.toString() ?? '';
  }

  static String? _asNullableString(dynamic value) {
    final String result = value?.toString() ?? '';
    return result.isEmpty ? null : result;
  }

  static bool _asBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      final String normalized = value.trim().toLowerCase();
      return normalized == 'true' || normalized == '1' || normalized == 'yes';
    }
    return false;
  }

  static double? _asNullableDouble(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is double) {
      return value;
    }
    if (value is int) {
      return value.toDouble();
    }
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  static List<String> _parseSchedule(dynamic value) {
    if (value is List) {
      return value
          .map((dynamic item) => item?.toString() ?? '')
          .where((String item) => item.isNotEmpty)
          .toList();
    }

    if (value is Map) {
      final List<String> result = <String>[];
      for (final dynamic item in value.values) {
        final String scheduleItem = item?.toString() ?? '';
        if (scheduleItem.isNotEmpty) {
          result.add(scheduleItem);
        }
      }
      return result;
    }

    return <String>[];
  }
}