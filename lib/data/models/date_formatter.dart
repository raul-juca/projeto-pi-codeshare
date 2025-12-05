import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

String formatTimeAgo(Timestamp? timestamp) {
  if (timestamp == null) {
    return 'Data desconhecida';
  }

  DateTime dateTime = timestamp.toDate();
  Duration diff = DateTime.now().difference(dateTime);

  if (diff.inSeconds < 60) {
    return 'agora mesmo';
  } else if (diff.inMinutes < 60) {
    return 'há ${diff.inMinutes} min';
  } else if (diff.inHours < 24) {
    return 'há ${diff.inHours} horas';
  } else if (diff.inDays < 7) {
    return 'há ${diff.inDays} dias';
  } else if (diff.inDays < 30) {
    int weeks = (diff.inDays / 7).floor();
    return 'há $weeks sem';
  } else if (diff.inDays < 365) {
    return DateFormat.MMMd('pt_BR').format(dateTime);
  } else {
    return DateFormat.yMMMd('pt_BR').format(dateTime);
  }
}
