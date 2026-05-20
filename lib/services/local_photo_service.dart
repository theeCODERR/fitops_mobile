import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum PhotoEntity { members, staff }

/// Stores person photos on-device until cloud storage is wired up.
class LocalPhotoService {
  LocalPhotoService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<Directory> _entityDir(String gymUid, PhotoEntity entity) async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, 'fitops_photos', gymUid, entity.name));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _file(String gymUid, PhotoEntity entity, String id) async {
    final dir = await _entityDir(gymUid, entity);
    return File(p.join(dir.path, '$id.jpg'));
  }

  Future<bool> hasPhoto(String gymUid, PhotoEntity entity, String id) async {
    if (kIsWeb) return false;
    return (await _file(gymUid, entity, id)).exists();
  }

  Future<File?> getPhotoFile(String gymUid, PhotoEntity entity, String id) async {
    if (kIsWeb) return null;
    final file = await _file(gymUid, entity, id);
    return file.existsSync() ? file : null;
  }

  Future<void> savePhoto({
    required String gymUid,
    required PhotoEntity entity,
    required String id,
    required File source,
  }) async {
    if (kIsWeb) return;
    final dest = await _file(gymUid, entity, id);
    await source.copy(dest.path);
    final collection = entity == PhotoEntity.members ? 'members' : 'staff';
    await _db.collection('gyms').doc(gymUid).collection(collection).doc(id).update({
      'hasLocalPhoto': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deletePhoto(String gymUid, PhotoEntity entity, String id) async {
    if (kIsWeb) return;
    final file = await _file(gymUid, entity, id);
    if (await file.exists()) {
      await file.delete();
    }
    final collection = entity == PhotoEntity.members ? 'members' : 'staff';
    await _db.collection('gyms').doc(gymUid).collection(collection).doc(id).update({
      'hasLocalPhoto': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deletePhotoFile(String gymUid, PhotoEntity entity, String id) =>
      deletePhoto(gymUid, entity, id);
}
