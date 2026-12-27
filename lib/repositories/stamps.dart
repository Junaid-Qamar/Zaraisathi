import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Records who entered or changed a document: always the signed-in person,
/// even when a facilitator works on behalf of a farmer.
Map<String, dynamic> stamps({required bool isNew}) {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  return {
    'updatedAt': FieldValue.serverTimestamp(),
    'updatedBy': uid,
    if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    if (isNew) 'createdBy': uid,
  };
}
