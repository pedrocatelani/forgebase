import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/utils/badges.dart';

void openPlayer(BuildContext context, String uid) {
  if (uid == FirebaseAuth.instance.currentUser?.uid) {
    Navigator.pushNamed(context, '/user');
  } else {
    Navigator.pushNamed(context, '/player', arguments: {'uid': uid});
  }
}

void openBadges(
  BuildContext context, {
  required String uid,
  required String name,
  required BadgeStats stats,
  required ForgeBadge? featured,
}) {
  Navigator.pushNamed(
    context,
    '/badges',
    arguments: {
      'uid': uid,
      'name': name,
      'deckCount': stats.deckCount,
      'sasTop5': stats.sasTop5,
      'tournamentPoints': stats.tournamentPoints,
      'featured': featured?.id ?? '',
    },
  );
}
