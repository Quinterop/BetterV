import 'package:flutter/material.dart';
import 'package:velib_dogshit/bike.dart';
import 'package:velib_dogshit/station.dart';
import 'package:velib_dogshit/stations_api.dart';

Future<void> showStationPopup(
  BuildContext context, {
  required Station station,
  bool? forceFullScreen,
}) {
  final mediaQuery = MediaQuery.of(context);
  final isCoverScreen = forceFullScreen ?? mediaQuery.size.shortestSide < 360;
  final heightFactor = isCoverScreen ? 0.95 : 0.5;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return FractionallySizedBox(
        heightFactor: heightFactor,
        alignment: Alignment.bottomCenter,
        child: _StationPopupBody(station: station, isFullScreen: isCoverScreen),
      );
    },
  );
}

class _StationPopupBody extends StatefulWidget {
  final Station station;
  final bool isFullScreen;
  const _StationPopupBody({required this.station, required this.isFullScreen});

  @override
  State<_StationPopupBody> createState() => _StationPopupBodyState();
}

class _StationPopupBodyState extends State<_StationPopupBody> {
  late final Future<List<Bike>> _bikesFuture;

  @override
  void initState() {
    super.initState();
    final stationName = widget.station.name?.trim();
    _bikesFuture = stationName == null || stationName.isEmpty
        ? Future.value(<Bike>[])
        : StationsApi.fetchBikes(stationName);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Bike>>(
      future: _bikesFuture,
      builder: (context, snapshot) {
        final bikes = snapshot.data ?? <Bike>[];
        final sortedBikes = List<Bike>.from(bikes)
          ..sort((a, b) {
            final electricCompare = (b.electric ? 1 : 0) - (a.electric ? 1 : 0);
            if (electricCompare != 0) return electricCompare;
            final rateCompare = b.rate.compareTo(a.rate);
            if (rateCompare != 0) return rateCompare;
            return b.batteryLevel.compareTo(a.batteryLevel);
          });

        return SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF101318),
              borderRadius: widget.isFullScreen
                  ? null
                  : const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 18,
                  offset: Offset(0, -6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                if (!widget.isFullScreen)
                  Center(
                    child: Container(
                      width: 48,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.station.name ?? "Station",
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${widget.station.nbBike + widget.station.nbEbike} bikes - ${widget.station.nbFreeDock + widget.station.nbFreeEDock} free docks",
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: const [
                      _HeaderCell(label: "Logo", width: 52),
                      _HeaderCell(label: "Number", flex: 2),
                      _HeaderCell(label: "Dock", flex: 1),
                      _HeaderCell(label: "Charge", flex: 1),
                      _HeaderCell(label: "Rating", flex: 1),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError)
                  Expanded(
                    child: Center(
                      child: Text(
                        "Failed to load bikes",
                        style: const TextStyle(color: Colors.white54),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: sortedBikes.isEmpty
                        ? const Center(
                            child: Text(
                              "No bike details available",
                              style: TextStyle(color: Colors.white54),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: sortedBikes.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final bike = sortedBikes[index];
                              return _BikeRow(bike: bike);
                            },
                          ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String label;
  final int flex;
  final double? width;

  const _HeaderCell({required this.label, this.flex = 1, this.width});

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: const TextStyle(
        color: Colors.white60,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: text);
    }

    return Expanded(flex: flex, child: text);
  }
}

class _BikeRow extends StatelessWidget {
  final Bike bike;

  const _BikeRow({required this.bike});

  @override
  Widget build(BuildContext context) {
    final logoIcon = bike.electric
        ? Icons.electric_bike_outlined
        : Icons.pedal_bike_outlined;
    final batteryIcon = bike.blockCause.isNotEmpty
        ? Icons.battery_alert
        : _batteryIcon(bike.batteryLevel, bike.electric);
    final logoColor = bike.blockCause.isNotEmpty
        ? Colors.redAccent
        : (bike.electric ? Colors.lightBlueAccent : Colors.lightGreen);
    final batteryColor = bike.blockCause.isNotEmpty
        ? Colors.red
        : _batteryColor(bike.batteryLevel, bike.electric);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Center(child: Icon(logoIcon, color: logoColor)),
          ),
          Expanded(
            flex: 2,
            child: Text(bike.name, style: const TextStyle(fontSize: 14)),
          ),
          Expanded(
            child: Text(
              bike.dockPosition.toString(),
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Expanded(child: Icon(batteryIcon, color: batteryColor)),
          Expanded(
            child: Row(
              children: [
                const Icon(Icons.star, size: 16, color: Colors.amber),
                const SizedBox(width: 4),
                Text(
                  bike.rate.toString(),
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _batteryIcon(int level, bool electric) {
    if (!electric) {
      return Icons.battery_0_bar;
    }
    if (level <= 0) return Icons.battery_0_bar;
    if (level == 1) return Icons.battery_2_bar;
    if (level == 2) return Icons.battery_4_bar;
    return Icons.battery_full;
  }

  Color _batteryColor(int level, bool electric) {
    if (!electric) {
      return Colors.white24;
    }
    if (level <= 0) return Colors.redAccent;
    if (level == 1) return Colors.orangeAccent;
    if (level == 2) return Colors.yellowAccent;
    return Colors.lightGreenAccent;
  }
}
