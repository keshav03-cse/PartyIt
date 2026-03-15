import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class InternetService {
  final _controller = StreamController<bool>.broadcast();

  Stream<bool> get status async* {
    yield await _check();
    yield* _controller.stream;
  }

  InternetService() {
    Connectivity().onConnectivityChanged.listen((_) async {
      _controller.add(await _check());
    });
  }

  Future<bool> _check() async {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  }

  void dispose() => _controller.close();
}
