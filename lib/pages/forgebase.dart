import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/pages/about.dart';
import 'package:forgebase/pages/admin_feedback_detail.dart';
import 'package:forgebase/pages/admin_feedbacks.dart';
import 'package:forgebase/pages/badges.dart';
import 'package:forgebase/pages/complete_profile.dart';
import 'package:forgebase/pages/deck.dart';
import 'package:forgebase/pages/edituser.dart';
import 'package:forgebase/pages/feedback.dart';
import 'package:forgebase/pages/home.dart';
import 'package:forgebase/pages/idscanner.dart';
import 'package:forgebase/pages/mastervault.dart';
import 'package:forgebase/pages/player.dart';
import 'package:forgebase/pages/search.dart';
import 'package:forgebase/pages/settings.dart';
import 'package:forgebase/pages/sync_select.dart';
import 'package:forgebase/pages/tournament.dart';
import 'package:forgebase/pages/tournament_add_player.dart';
import 'package:forgebase/pages/tournament_create.dart';
import 'package:forgebase/pages/tournament_join.dart';
import 'package:forgebase/pages/tournaments.dart';
import 'package:forgebase/pages/user.dart';
import 'package:forgebase/pages/login.dart';
import 'package:forgebase/pages/register.dart';

class ForgeBaseApp extends StatelessWidget {
  ForgeBaseApp({super.key, this.initialRoute = "/login"});

  final String initialRoute;

  final ThemeData geistoidTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Color(0xFF1C1B22),
    primaryColor: Color(0xFFB692F6),
    colorScheme: ColorScheme.dark(
      primary: Color(0xFFB692F6),
      secondary: Color(0xFFFFB800),
      surface: Color(0xFF2A2930),
      onSurface: Colors.white,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Color(0xFF39364B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: geistoidTheme,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      routes: {
        "/about": (context) => AboutPage(),
        "/badges": (context) => BadgesPage(),
        "/admin/feedback": (context) => AdminFeedbackDetailPage(),
        "/admin/feedbacks": (context) => AdminFeedbacksPage(),
        "/camera": (context) => QRScannerScreen(),
        "/complete-profile": (context) => CompleteProfilePage(),
        "/deck": (context) => DeckPage(),
        "/edituser": (context) => EditUserPage(),
        "/feedback": (context) => FeedbackPage(),
        "/home": (context) => HomePage(),
        "/login": (context) => LoginPage(),
        "/mastervault": (context) => MasterVault(),
        "/player": (context) => PlayerPage(),
        "/register": (context) => RegisterPage(),
        "/search": (context) => SearchPage(),
        "/user": (context) => UserPage(),
        "/settings": (context) => SettingsPage(),
        "/sync-select": (context) => SyncSelectPage(),
        "/tournament": (context) => TournamentPage(),
        "/tournament/add-player": (context) => TournamentAddPlayerPage(),
        "/tournament/create": (context) => TournamentCreatePage(),
        "/tournament/join": (context) => TournamentJoinPage(),
        "/tournaments": (context) => TournamentsPage(),
      },
      debugShowCheckedModeBanner: false,
      initialRoute: initialRoute,
    );
  }
}
