import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class PremiumService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  String? _getCurrentUid() {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<bool> isUserPremium() async {
    final uid = _getCurrentUid();
    if (uid == null) return false;

    final snapshot = await _db.child('users/$uid/premium').get();
    return snapshot.value == true;
  }

  Future<void> setUserPremium(bool isPremium) async {
    final uid = _getCurrentUid();
    if (uid == null) return;

    await _db.child('users/$uid/premium').set(isPremium);
  }
}
