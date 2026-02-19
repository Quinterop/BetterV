class Bike {
  //   "bikeBatteryLevel": "2_SUR_3",
  // "bikeBlockCause": "",
  // "bikeElectric": "yes",
  // "bikeName": "85723",
  // "bikeRate": 3,
  // "bikeStatus": "disponible",
  // "dockPosition": "8",
  // "lastRateDate": "2026-02-09T07:41:02Z",
  // "numberOfRates": 9,
  // "stationId": 82567101,
  int batteryLevel;
  bool electric;
  String name;
  int rate;
  bool available;
  int dockPosition;
  int numberOfRates;
  int stationId;
  DateTime lastRateDate;
  String blockCause;

  Bike({
    required this.batteryLevel,
    required this.electric,
    required this.name,
    required this.rate,
    required this.available,
    required this.dockPosition,
    required this.numberOfRates,
    required this.stationId,
    required this.lastRateDate,
    required this.blockCause,
  });

  Bike.fromJson(Map<String, dynamic> json)
    : batteryLevel = _parseBatteryLevel(json["bikeBatteryLevel"]),
      electric = json["bikeElectric"] == "yes",
      name = json["bikeName"]?.toString() ?? "",
      rate = _parseInt(json["bikeRate"]),
      available = json["bikeStatus"] == "disponible",
      dockPosition = _parseInt(json["dockPosition"]),
      numberOfRates = _parseInt(json["numberOfRates"]),
      stationId = _parseInt(json["stationId"]),
      lastRateDate = _parseDate(json["lastRateDate"]),
      blockCause = json["bikeBlockCause"];

  static int _parseBatteryLevel(dynamic value) {
    if (value == null) {
      return 0;
    }
    final raw = value.toString();
    final firstPart = raw.split("_").first;
    return int.tryParse(firstPart) ?? 0;
  }

  static int _parseInt(dynamic value) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? "") ?? 0;
  }

  static DateTime _parseDate(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? "");
    return parsed ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
}
