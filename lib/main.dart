import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/firebase_options.dart';
import 'package:forgebase/pages/forgebase.dart';
import 'package:forgebase/theme/theme_controller.dart';
import 'package:forgebase/utils/_firebase_collections.dart';

Future<String> _resolveInitialRoute() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return '/login';
  try {
    final email = user.email?.trim().toLowerCase() ?? '';
    if (email.isNotEmpty &&
        !await FirebaseColletion().userDocumentExists(email)) {
      return '/complete-profile';
    }
  } catch (_) {}
  return '/user';
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await ThemeController.instance.loadCached();
  final initialRoute = await _resolveInitialRoute();
  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('pt', 'BR'), Locale('en'), Locale('es')],
      path: 'assets/translations',
      fallbackLocale: const Locale('pt', 'BR'),
      child: ForgeBaseApp(initialRoute: initialRoute),
    ),
  );
}
