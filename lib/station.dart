import 'package:velib_dogshit/bike.dart';

class Station {
  double lat;
  double lon;
  String code;
  String? name;
  String? stationType;
  bool working;
  String? type;
  int nbBike;
  int nbEbike;
  int nbFreeDock;
  int nbFreeEDock;
  int nbDock;
  int nbEDock;
  int nbBikeOverflow;
  int nbEBikeOverflow;
  String? kioskState;
  String? overflow;
  String? overflowActivation;
  int maxBikeOverflow;
  int densityLevel;
  int nbBikeBlockedToCollect;
  int nbBikeBlockedToFixInStation;
  int nbTotalUsableBike;
  int nbTotalUsableEBike;
  List<Bike> bikes;

  Station({
    required this.lat,
    required this.lon,
    required this.code,
    required this.name,
    required this.stationType,
    required this.working,
    required this.type,
    required this.nbBike,
    required this.nbEbike,
    required this.nbFreeDock,
    required this.nbFreeEDock,
    required this.nbDock,
    required this.nbEDock,
    required this.nbBikeOverflow,
    required this.nbEBikeOverflow,
    required this.kioskState,
    required this.overflow,
    required this.overflowActivation,
    required this.maxBikeOverflow,
    required this.densityLevel,
    required this.nbBikeBlockedToCollect,
    required this.nbBikeBlockedToFixInStation,
    required this.nbTotalUsableBike,
    required this.nbTotalUsableEBike,
    required this.bikes,
  });

  Station.fromJson(Map<String, dynamic> json)
    : lat = ((json["station"]?["gps"]?["latitude"]) as num?)?.toDouble() ?? 0,
      lon = ((json["station"]?["gps"]?["longitude"]) as num?)?.toDouble() ?? 0,
      code = (json["station"]?["code"])?.toString() ?? "",
      name = json["station"]?["name"] as String?,
      stationType = json["station"]?["stationType"] as String?,
      working = (json["station"]?["state"] as String?) == "Operative",
      type = json["station"]?["type"] as String?,
      nbBike = (json["nbBike"] as num?)?.toInt() ?? 0,
      nbEbike = (json["nbEbike"] as num?)?.toInt() ?? 0,
      nbFreeDock = (json["nbFreeDock"] as num?)?.toInt() ?? 0,
      nbFreeEDock = (json["nbFreeEDock"] as num?)?.toInt() ?? 0,
      nbDock = (json["nbDock"] as num?)?.toInt() ?? 0,
      nbEDock = (json["nbEDock"] as num?)?.toInt() ?? 0,
      nbBikeOverflow = (json["nbBikeOverflow"] as num?)?.toInt() ?? 0,
      nbEBikeOverflow = (json["nbEBikeOverflow"] as num?)?.toInt() ?? 0,
      kioskState = json["kioskState"] as String?,
      overflow = json["overflow"] as String?,
      overflowActivation = json["overflowActivation"] as String?,
      maxBikeOverflow = (json["maxBikeOverflow"] as num?)?.toInt() ?? 0,
      densityLevel = (json["densityLevel"] as num?)?.toInt() ?? 0,
      nbBikeBlockedToCollect =
          (json["nbBikeBlockedToCollect"] as num?)?.toInt() ?? 0,
      nbBikeBlockedToFixInStation =
          (json["nbBikeBlockedToFixInStation"] as num?)?.toInt() ?? 0,
      nbTotalUsableBike = 0,
      nbTotalUsableEBike = 0,
      bikes = [];
}
