import 'package:flutter/material.dart';
import 'user_model.dart';

class AppState extends ChangeNotifier {
  UserModel? _currentUser;

  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  String get uid => _currentUser?.uid ?? '';

  void setUser(UserModel user) {
    _currentUser = user;
    notifyListeners();
  }

  void clearUser() {
    _currentUser = null;
    notifyListeners();
  }

  void updatePhoto(String url) {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(photoUrl: url);
    notifyListeners();
  }
}

