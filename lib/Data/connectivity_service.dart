import 'package:connectivity_plus/connectivity_plus.dart';

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  Future<bool> isConnected() async {
    final result = await _connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  Stream<List<ConnectivityResult>> get connectivityStream =>
      _connectivity.onConnectivityChanged;

  // StreamSubscription<List<ConnectivityResult>> listen(
  //     Future<void> Function() onConnected,
  //     )
  // {
  //
  //   return connectivityStream.listen((result) async {
  //
  //     print("Connectivity Changed : $result");
  //
  //     if (!result.contains(ConnectivityResult.none)) {
  //
  //       print("🌐 Internet Connected");
  //
  //       await onConnected();
  //
  //     } else {
  //
  //       print("❌ Internet Disconnected");
  //
  //     }
  //
  //   });
  //
  // }
  StreamSubscription<List<ConnectivityResult>> listen(
      Future<void> Function(bool isConnected) onConnectivityChanged,
      ) {
    return connectivityStream.listen((result) async {

      final bool connected = !result.contains(ConnectivityResult.none);

      print("Connectivity Changed : $result");

      if (connected) {
        print("🌐 Internet Connected");
      } else {
        print("❌ Internet Disconnected");
      }

      await onConnectivityChanged(connected);
    });
  }
}