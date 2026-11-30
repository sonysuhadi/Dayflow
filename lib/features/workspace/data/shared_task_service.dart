
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SharedTaskService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser!.uid;

  CollectionReference<Map<String, dynamic>> _tasks(String workspaceId) {
    return _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('tasks');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getTasks(String workspaceId) {
    return _tasks(workspaceId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<List<Map<String, dynamic>>> getMembers(
    String workspaceId,
  ) async {
    final snapshot = await _db
        .collection('workspaces')
        .doc(workspaceId)
        .collection('members')
        .orderBy('name')
        .get();

    return snapshot.docs.map((doc) {
      return {
        'uid': doc.id,
        ...doc.data(),
      };
    }).toList();
  }

  Future<void> createTask({
    required String workspaceId,
    required String title,
    String description = '',
    String priority = 'medium',
    String? assigneeId,
    String? assigneeName,
    DateTime? dueDate,
  }) async {
    final task = {
      'title': title.trim(),
      'description': description.trim(),
      'status': 'todo',
      'priority': priority,
      'assigneeId': assigneeId,
      'assigneeName': assigneeName,
      'createdBy': _uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'dueDate': dueDate == null ? null : Timestamp.fromDate(dueDate),
    };

    await _tasks(workspaceId).add(task);
  }

  Future<void> updateStatus({
    required String workspaceId,
    required String taskId,
    required String status,
  }) async {
    await _tasks(workspaceId).doc(taskId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateAssignee({
    required String workspaceId,
    required String taskId,
    String? assigneeId,
    String? assigneeName,
  }) async {
    await _tasks(workspaceId).doc(taskId).update({
      'assigneeId': assigneeId,
      'assigneeName': assigneeName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTask({
    required String workspaceId,
    required String taskId,
  }) async {
    await _tasks(workspaceId).doc(taskId).delete();
  }
}
