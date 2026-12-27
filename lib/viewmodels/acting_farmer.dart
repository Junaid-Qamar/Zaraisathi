import 'package:flutter/foundation.dart';

import '../models/user_model.dart';

/// The farmer a facilitator is currently helping (null otherwise).
class ActingFarmer extends ChangeNotifier {
  UserModel? _farmer;
  UserModel? get farmer => _farmer;

  void select(UserModel? farmer) {
    if (_farmer?.uid == farmer?.uid) return;
    _farmer = farmer;
    notifyListeners();
  }
}
