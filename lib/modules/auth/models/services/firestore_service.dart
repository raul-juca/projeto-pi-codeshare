import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<bool> amIAdmin() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return false;

    try {
      final userDoc = await _db
          .collection('usuarios')
          .doc(currentUser.uid)
          .get();
      return (userDoc.data()?['isAdmin'] == true);
    } catch (e) {
      print("Erro ao verificar status de Admin: $e");
      return false;
    }
  }

  Future<bool> isCurrentUserBanned() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return true;

    try {
      final userDoc = await _db
          .collection('usuarios')
          .doc(currentUser.uid)
          .get();
      return (userDoc.data()?['isBanned'] == true);
    } catch (e) {
      print("Erro ao verificar status de banimento: $e");
      return true;
    }
  }

  Future<void> setVerifiedStatus(String targetUserId, bool isVerified) async {
    final bool isAdmin = await amIAdmin();
    if (!isAdmin) {
      throw Exception(
        "Permissão negada. Apenas administradores podem verificar contas.",
      );
    }

    await _db.collection('usuarios').doc(targetUserId).update({
      'isVerified': isVerified,
      'verifiedBy': _auth.currentUser!.uid,
      'verifiedTimestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> banUser(String targetUserId, bool ban) async {
    final bool isAdmin = await amIAdmin();
    if (!isAdmin) {
      throw Exception("Permissão negada. Você não é um administrador.");
    }

    await _db.collection('usuarios').doc(targetUserId).update({
      'isBanned': ban,
      'bannedBy': _auth.currentUser!.uid,
      'banTimestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteComment(
    String postId,
    String commentId,
    String commentOwnerId,
  ) async {
    final String currentUserId = _auth.currentUser!.uid;

    try {
      final bool isAdmin = await amIAdmin();
      if (commentOwnerId != currentUserId && !isAdmin) {
        throw Exception("Você não tem permissão para deletar este comentário.");
      }

      await _db
          .collection('posts')
          .doc(postId)
          .collection('comentarios')
          .doc(commentId)
          .delete();
    } catch (e) {
      print("Erro ao deletar comentário: $e");
      rethrow;
    }
  }

  Future<void> deletePost(String postId) async {
    final String currentUserId = _auth.currentUser!.uid;

    try {
      DocumentReference postRef = _db.collection('posts').doc(postId);
      DocumentSnapshot postSnap = await postRef.get();

      if (!postSnap.exists) {
        throw Exception("Post não encontrado");
      }

      Map<String, dynamic> postData = postSnap.data() as Map<String, dynamic>;
      final String postOwnerId = postData['idAutor'];
      final bool isAdmin = await amIAdmin();

      if (postOwnerId != currentUserId && !isAdmin) {
        throw Exception("Você não tem permissão para deletar este post.");
      }

      QuerySnapshot commentsSnap = await postRef
          .collection('comentarios')
          .get();
      WriteBatch batch = _db.batch();
      for (DocumentSnapshot doc in commentsSnap.docs) {
        batch.delete(doc.reference);
      }
      batch.delete(postRef);
      await batch.commit();
    } catch (e) {
      print("Erro ao deletar post: $e");
      rethrow;
    }
  }

  Future<void> toggleLikePost(String postId) async {
    final String currentUserId = _auth.currentUser!.uid;

    if (await isCurrentUserBanned()) {
      print("Ação negada: Usuário está banido.");
      return;
    }

    try {
      DocumentReference postRef = _db.collection('posts').doc(postId);
      DocumentSnapshot postSnap = await postRef.get();

      if (!postSnap.exists) {
        throw Exception("Post não encontrado");
      }

      Map<String, dynamic> data = postSnap.data() as Map<String, dynamic>;
      List<dynamic> likes = data['likes'] ?? [];

      if (likes.contains(currentUserId)) {
        await postRef.update({
          'likes': FieldValue.arrayRemove([currentUserId]),
        });
      } else {
        await postRef.update({
          'likes': FieldValue.arrayUnion([currentUserId]),
        });

        try {
          final Map<String, dynamic> postData =
              postSnap.data() as Map<String, dynamic>;
          final String postOwnerId = postData['idAutor'];

          if (currentUserId != postOwnerId) {
            final DocumentSnapshot userDoc = await _db
                .collection('usuarios')
                .doc(currentUserId)
                .get();
            final String currentUserName =
                (userDoc.data() as Map<String, dynamic>)['nome'] ?? 'Alguém';
            final String currentUserPhotoUrl =
                (userDoc.data() as Map<String, dynamic>)['fotoUrl'] ?? '';

            await _db
                .collection('usuarios')
                .doc(postOwnerId)
                .collection('notifications')
                .add({
                  "type": "like",
                  "fromUserName": currentUserName,
                  "fromUserId": currentUserId,
                  "fromUserPhotoUrl": currentUserPhotoUrl,
                  "postId": postId,
                  "timestamp": FieldValue.serverTimestamp(),
                  "read": false,
                });
          }
        } catch (e) {
          print("Erro ao criar notificação de like: $e");
        }
      }
    } catch (e) {
      print("Erro ao dar like/deslike no post: $e");
    }
  }

  Future<void> addComment(String postId, String commentText) async {
    if (await isCurrentUserBanned()) {
      print("Ação negada: Usuário está banido.");
      return;
    }

    try {
      final String currentUserId = _auth.currentUser!.uid;
      final DocumentSnapshot userDoc = await _db
          .collection('usuarios')
          .doc(currentUserId)
          .get();

      if (!userDoc.exists) {
        throw Exception("Usuário não encontrado.");
      }

      final String userName =
          (userDoc.data() as Map<String, dynamic>)['nome'] ?? 'Usuário Anônimo';
      final String userPhotoUrl =
          (userDoc.data() as Map<String, dynamic>)['fotoUrl'] ?? '';

      CollectionReference commentsCollection = _db
          .collection('posts')
          .doc(postId)
          .collection('comentarios');

      await commentsCollection.add({
        'text': commentText,
        'userId': currentUserId,
        'userName': userName,
        'timestamp': FieldValue.serverTimestamp(),
      });

      try {
        final DocumentSnapshot postSnap = await _db
            .collection('posts')
            .doc(postId)
            .get();
        if (!postSnap.exists) return;

        final Map<String, dynamic> postData =
            postSnap.data() as Map<String, dynamic>;
        final String postOwnerId = postData['idAutor'];

        if (currentUserId != postOwnerId) {
          await _db
              .collection('usuarios')
              .doc(postOwnerId)
              .collection('notifications')
              .add({
                "type": "comment",
                "fromUserName": userName,
                "fromUserId": currentUserId,
                "fromUserPhotoUrl": userPhotoUrl,
                "postId": postId,
                "commentText": commentText,
                "timestamp": FieldValue.serverTimestamp(),
                "read": false,
              });
        }
      } catch (e) {
        print("Erro ao criar notificação de comentário: $e");
      }
    } catch (e) {
      print("Erro ao adicionar comentário: $e");
    }
  }

  Future<void> followUser(String targetUserId) async {
    try {
      final String currentUserId = _auth.currentUser!.uid;
      if (currentUserId == targetUserId) {
        return;
      }

      WriteBatch batch = _db.batch();
      DocumentReference currentUserDoc = _db
          .collection('usuarios')
          .doc(currentUserId);
      batch.update(currentUserDoc, {
        'seguindo': FieldValue.arrayUnion([targetUserId]),
      });
      DocumentReference targetUserDoc = _db
          .collection('usuarios')
          .doc(targetUserId);
      batch.update(targetUserDoc, {
        'seguidores': FieldValue.arrayUnion([currentUserId]),
      });
      await batch.commit();

      try {
        final DocumentSnapshot userDoc = await _db
            .collection('usuarios')
            .doc(currentUserId)
            .get();
        final String currentUserName =
            (userDoc.data() as Map<String, dynamic>)['nome'] ?? 'Alguém';
        final String currentUserPhotoUrl =
            (userDoc.data() as Map<String, dynamic>)['fotoUrl'] ?? '';

        await _db
            .collection('usuarios')
            .doc(targetUserId)
            .collection('notifications')
            .add({
              "type": "follow",
              "fromUserName": currentUserName,
              "fromUserId": currentUserId,
              "fromUserPhotoUrl": currentUserPhotoUrl,
              "timestamp": FieldValue.serverTimestamp(),
              "read": false,
            });
      } catch (e) {
        print("Erro ao criar notificação de follow: $e");
      }
    } catch (e) {
      print("Erro ao seguir usuário: $e");
    }
  }

  Future<void> unfollowUser(String targetUserId) async {
    try {
      final String currentUserId = _auth.currentUser!.uid;
      WriteBatch batch = _db.batch();
      DocumentReference currentUserDoc = _db
          .collection('usuarios')
          .doc(currentUserId);
      batch.update(currentUserDoc, {
        'seguindo': FieldValue.arrayRemove([targetUserId]),
      });
      DocumentReference targetUserDoc = _db
          .collection('usuarios')
          .doc(targetUserId);
      batch.update(targetUserDoc, {
        'seguidores': FieldValue.arrayRemove([currentUserId]),
      });
      await batch.commit();
    } catch (e) {
      print("Erro ao deixar de seguir usuário: $e");
    }
  }
}
