import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:velib_dogshit/station.dart';
import 'bike.dart';

class StationsApi {
  static const String baseUrl =
      "https://opendata.paris.fr/api/explore/v2.1/catalog";

  static Future<List<Bike>> fetchBikes(String stationName) async {
    final List<Bike> bikes = [];
    final url = Uri.parse(
      'https://www.velib-metropole.fr/api/secured/searchStation',
    );

    final headers = {
      'Accept-Encoding': 'gzip',
      'Authorization': 'Bearer null',
      'Connection': 'Keep-Alive',
      'Content-Type': 'application/json; charset=UTF-8',
      'User-Agent': 'okhttp/5.1.0',
    };

    final body = jsonEncode({
      'disponibility': 'yes',
      'stationName': stationName,
    });

    try {
      final response = await http.post(url, headers: headers, body: body);

      print('Status: ${response.statusCode}');
      print('Response: ${response.body}');
      final dataList = jsonDecode(response.body);
      final bikesList = _extractBikesList(dataList);
      for (final bike in bikesList) {
        if (bike is Map<String, dynamic>) {
          bikes.add(Bike.fromJson(bike));
        }
      }
    } catch (e) {
      throw ('error fetching bikes');
    }
    debugPrint(bikes.toString());
    return bikes;
  }

  static List<dynamic> _extractBikesList(dynamic data) {
    if (data is List) {
      if (data.isEmpty) {
        return const [];
      }
      final first = data.first;
      if (first is Map<String, dynamic>) {
        final bikes = first["bikes"];
        if (bikes is List) {
          return bikes;
        }
        if (first.containsKey("bikeName")) {
          return data;
        }
      }
      return const [];
    }

    if (data is Map<String, dynamic>) {
      final bikes = data["bikes"];
      if (bikes is List) {
        return bikes;
      }
      final results = data["results"];
      if (results is List) {
        return results;
      }
    }

    return const [];
  }

  // static Future<List<Station>> oldfetchStations() async {
  // final List<Station> stations = <Station>[];
  // final uri = Uri.parse(
  //   "$baseUrl/datasets/velib-emplacement-des-stations/exports/json",
  // );

  // try {
  //   final response = await http
  //       .get(uri)
  //       .timeout(
  //         const Duration(seconds: 15),
  //         onTimeout: () => throw Exception("stations request timed out"),
  //       );
  //   if (response.statusCode != 200) {
  //     throw Exception("station call failed: ${response.statusCode}");
  //   }

  //   final dataList = jsonDecode(response.body);
  //   print(dataList);
  //   if (dataList is List && dataList.isNotEmpty) {}
  //   print(dataList);
  //   for (final station in dataList) {
  //     stations.add(Station.fromJson(station));
  //   }
  //   return stations;
  // } catch (e) {
  //   throw Exception("fetchStations error: $e");
  // }
  // }

  static Future<List<Station>> fetchStations({
    double gpsTopLatitude = 49.05546,
    double gpsTopLongitude = 2.662193,
    double gpsBotLatitude = 48.572554,
    double gpsBotLongitude = 1.898879,
  }) async {
    final List<Station> stations = <Station>[];
    final uri = Uri.parse("https://www.velib-metropole.fr/api/map/details")
        .replace(
          queryParameters: <String, String>{
            "gpsTopLatitude": gpsTopLatitude.toString(),
            "gpsTopLongitude": gpsTopLongitude.toString(),
            "gpsBotLatitude": gpsBotLatitude.toString(),
            "gpsBotLongitude": gpsBotLongitude.toString(),
          },
        );

    final headers = <String, String>{
      "Accept-Encoding": "gzip",
      "Authorization":
          "Basic bW9iYTokMnkkMTAkRXNJYUk2LkRsZTh1elJGLlZGTEVKdTJ5MDJkc2xILnY3cUVvUkJHZ041MHNldUZpUkU1Ny4=",
      "Connection": "Keep-Alive",
      "Host": "www.velib-metropole.fr",
      "User-Agent": "okhttp/5.1.0",
    };

    final response = await http
        .get(uri, headers: headers)
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw Exception("map details request timed out"),
        );

    if (response.statusCode != 200) {
      throw Exception("map details call failed: ${response.statusCode}");
    }
    final dataList = jsonDecode(response.body);
    for (final station in dataList) {
      stations.add(Station.fromJson(station));
    }
    return stations;
  }
}
