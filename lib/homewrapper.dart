import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'screens/screens/No intenetscreen.dart';

class NetworkWrapper extends StatefulWidget {
  final Widget child;

  const NetworkWrapper({super.key, required this.child});

  @override
  State<NetworkWrapper> createState() => _NetworkWrapperState();
}

class _NetworkWrapperState extends State<NetworkWrapper> {
  bool _isConnected = true;

  late StreamSubscription _subscription;

  @override
  void initState() {
    super.initState();

    _checkConnection();

    _subscription =
        Connectivity().onConnectivityChanged.listen((result) {
          setState(() {
            _isConnected = result != ConnectivityResult.none;
          });
        });
  }

  Future<void> _checkConnection() async {
    final result = await Connectivity().checkConnectivity();

    setState(() {
      _isConnected = result != ConnectivityResult.none;
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _isConnected
        ? widget.child
        : const NoInternetScreen();
  }
}