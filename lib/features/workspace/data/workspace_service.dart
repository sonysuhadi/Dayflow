
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WorkspaceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _workspaces =>
      _db.collection('workspaces');

  CollectionReference<Map<String, dynamic>> get _inviteCodes =>
      _db.collection('inviteCodes');

  Stream<QuerySnapshot<Map<String, dynamic>>> getWorkspaces() {
    return _workspaces
        .where('memberIds', arrayContains: _uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMembers(
    String workspaceId,
  ) {
    return _workspaces
        .doc(workspaceId)
        .collection('members')
        .orderBy('joinedAt')
        .snapshots();
  }

  Future<String> _generateInviteCode() async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();

    for (var attempt = 0; attempt < 10; attempt++) {
      final code = List.generate(
        8,
        (_) => chars[random.nextInt(chars.length)],
      ).join();

      final snapshot = await _inviteCodes.doc(code).get();

      if (!snapshot.exists) return code;
    }

    throw Exception('Gagal membuat kode undangan. Coba lagi.');
  }

  Future<String> createWorkspace({
    required String name,
    String description = '',
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final workspaceName = name.trim();
    if (workspaceName.isEmpty) {
      throw Exception('Nama Workspace wajib diisi.');
    }

    final code = await _generateInviteCode();
    final workspaceRef = _workspaces.doc();
    final inviteRef = _inviteCodes.doc(code);
    final memberRef =
        workspaceRef.collection('members').doc(user.uid);

    final batch = _db.batch();

    batch.set(workspaceRef, {
      'name': workspaceName,
      'description': description.trim(),
      'ownerId': user.uid,
      'memberIds': [user.uid],
      'inviteCode': code,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(memberRef, {
      'uid': user.uid,
      'name': user.displayName ?? 'User',
      'email': user.email ?? '',
      'role': 'owner',
      'joinedAt': FieldValue.serverTimestamp(),
    });

    batch.set(inviteRef, {
      'workspaceId': workspaceRef.id,
      'workspaceName': workspaceName,
      'createdBy': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return code;
  }

  Future<void> joinWorkspaceByCode(String inputCode) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final code = inputCode.trim().toUpperCase();

    if (!RegExp(r'^[A-HJ-NP-Z2-9]{8}$').hasMatch(code)) {
      throw Exception('Format kode undangan tidak valid.');
    }

    final inviteRef = _inviteCodes.doc(code);

    await _db.runTransaction((transaction) async {
      final inviteSnapshot = await transaction.get(inviteRef);

      if (!inviteSnapshot.exists) {
        throw Exception('Kode undangan tidak ditemukan.');
      }

      final inviteData = inviteSnapshot.data()!;
      final workspaceId = inviteData['workspaceId'] as String;

      final workspaceRef = _workspaces.doc(workspaceId);
      final workspaceSnapshot = await transaction.get(workspaceRef);

      if (!workspaceSnapshot.exists) {
        throw Exception('Workspace tidak ditemukan.');
      }

      final workspaceData = workspaceSnapshot.data()!;
      final memberIds = List<String>.from(
        workspaceData['memberIds'] ?? [],
      );

      if (memberIds.contains(user.uid)) {
        throw Exception('Kamu sudah bergabung di Workspace ini.');
      }

      final memberRef =
          workspaceRef.collection('members').doc(user.uid);

      transaction.update(workspaceRef, {
        'memberIds': FieldValue.arrayUnion([user.uid]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      transaction.set(memberRef, {
        'uid': user.uid,
        'name': user.displayName ?? 'User',
        'email': user.email ?? '',
        'role': 'member',
        'joinedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<String?> getInviteCode(String workspaceId) async {
    final snapshot = await _workspaces.doc(workspaceId).get();
    return snapshot.data()?['inviteCode'] as String?;
  }

  Future<void> deleteWorkspace(String workspaceId) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Silakan login terlebih dahulu.');

    final workspaceRef = _workspaces.doc(workspaceId);
    final snapshot = await workspaceRef.get();

    if (!snapshot.exists) {
      throw Exception('Workspace tidak ditemukan.');
    }

    if (snapshot.data()?['ownerId'] != user.uid) {
      throw Exception('Hanya owner yang dapat menghapus Workspace.');
    }

    final members = await workspaceRef.collection('members').get();
    final batch = _db.batch();

    for (final member in members.docs) {
      batch.delete(member.reference);
    }

    final code = snapshot.data()?['inviteCode'] as String?;
    if (code != null) {
      batch.delete(_inviteCodes.doc(code));
    }

    batch.delete(workspaceRef);
    await batch.commit();
  }
}
