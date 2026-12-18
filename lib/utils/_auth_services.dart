import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/theme/theme_controller.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/star_aember_service.dart';
import 'package:forgebase/utils/dok_api.dart';
import 'package:forgebase/utils/language.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseColletion _database = FirebaseColletion();
  final dokApi = DoKApi();

  Future<void> login(
    String email,
    String password,
    BuildContext context,
  ) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      // ignore: unnecessary_null_comparison
      if (credential != null) {
        final language = await _database.getUserLanguage(
          credential.user!.email!,
        );
        // ignore: use_build_context_synchronously
        await context.setLocale(localeFromLanguageCode(language));
        await StarAemberService().applyProfileTheme().catchError((_) {});
        // ignore: use_build_context_synchronously
        Navigator.pushReplacementNamed(context, '/home');
      }
      // ignore: unused_catch_clause
    } on FirebaseAuthException catch (ex) {
      final snackBar = SnackBar(
        content: Text(translate('AUTH.EMAIL_OR_PASSWORD_INVALID')),
      );
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }
  }

  Future<void> register(
    String name,
    String email,
    String password,
    String confirmPassword,
    // ignore: non_constant_identifier_names
    String apiKey,
    String language,
    BuildContext context,
  ) async {
    try {
      if (password == confirmPassword) {
        final normalizedEmail = email.trim().toLowerCase();
        String dokiD = 'c340a4e0-eec2-4b80-b333-178b65b6f596';
        final result = await dokApi.getStatistics(dokiD, apiKey);

        if (result['status'] == 200) {
          UserCredential credential = await _auth
              .createUserWithEmailAndPassword(
                email: normalizedEmail,
                password: password,
              );
          await credential.user!.updateDisplayName(name);

          var data = {
            'user': normalizedEmail,
            'api_key': apiKey,
            'user_image': '',
            'language': normalizeLanguageCode(language),
          };

          await _database.insertUser(normalizedEmail, data);
          await _database
              .syncProfile(name: name, docs: const [])
              .catchError((_) {});

          // ignore: use_build_context_synchronously
          Navigator.pushReplacementNamed(context, "/home");
        } else {
          final snackBar = SnackBar(
            content: Text(translate('AUTH.API_KEY_INVALID')),
          );
          // ignore: use_build_context_synchronously
          ScaffoldMessenger.of(context).showSnackBar(snackBar);
        }
      } else {
        final snackBar = SnackBar(
          content: Text(translate('AUTH.PASSWORDS_ARE_DIFFERENT')),
        );
        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(context).showSnackBar(snackBar);
      }
      // ignore: unused_catch_clause
    } on FirebaseAuthException catch (ex) {
      final snackBar = SnackBar(
        content: Text(translate('AUTH.REGISTER_ERROR')),
      );
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }
  }

  static Future<void>? _googleInit;

  static Future<void> _ensureGoogleInit() {
    return _googleInit ??= GoogleSignIn.instance.initialize();
  }

  Future<AuthCredential> _googleCredential() async {
    await _ensureGoogleInit();
    final account = await GoogleSignIn.instance.authenticate();
    return GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
  }

  bool get hasPasswordProvider =>
      _auth.currentUser?.providerData.any((p) => p.providerId == 'password') ??
      false;

  bool get isGoogleOnly {
    final providers =
        _auth.currentUser?.providerData.map((p) => p.providerId).toList() ?? [];
    return providers.contains('google.com') && !providers.contains('password');
  }

  Future<void> signInWithGoogle(BuildContext context) async {
    try {
      final credential = await _googleCredential();
      final result = await _auth.signInWithCredential(credential);
      final email = result.user?.email?.trim().toLowerCase();
      if (email == null || email.isEmpty) throw StateError('no email');

      if (await _database.userDocumentExists(email)) {
        final language = await _database.getUserLanguage(email);
        if (!context.mounted) return;
        await context.setLocale(localeFromLanguageCode(language));
        await StarAemberService().applyProfileTheme().catchError((_) {});
        if (!context.mounted) return;
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        if (!context.mounted) return;
        Navigator.pushReplacementNamed(context, '/complete-profile');
      }
    } on GoogleSignInException catch (ex) {
      if (ex.code == GoogleSignInExceptionCode.canceled) return;
      _showError(context, 'AUTH.GOOGLE_ERROR');
    } catch (_) {
      _showError(context, 'AUTH.GOOGLE_ERROR');
    }
  }

  void _showError(BuildContext context, String key) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(translate(key))));
  }

  Future<bool> completeProfile(
    String name,
    String apiKey,
    String language,
    BuildContext context,
  ) async {
    try {
      final user = _auth.currentUser;
      final email = user?.email?.trim().toLowerCase();
      if (user == null || email == null || email.isEmpty) {
        _showError(context, 'AUTH.GOOGLE_ERROR');
        return false;
      }

      final key = apiKey.trim();
      String dokiD = 'c340a4e0-eec2-4b80-b333-178b65b6f596';
      final result = await dokApi.getStatistics(dokiD, key);
      if (!context.mounted) return false;
      if (result['status'] != 200) {
        _showError(context, 'AUTH.API_KEY_INVALID');
        return false;
      }

      final displayName = name.trim();
      if (displayName.isNotEmpty && displayName != user.displayName) {
        await user.updateDisplayName(displayName);
      }

      await _database.insertUser(email, {
        'user': email,
        'api_key': key,
        'user_image': '',
        'language': normalizeLanguageCode(language),
      });
      await _database
          .syncProfile(
            name: displayName.isNotEmpty ? displayName : null,
            docs: const [],
          )
          .catchError((_) {});

      if (!context.mounted) return true;
      await context.setLocale(
        localeFromLanguageCode(normalizeLanguageCode(language)),
      );
      if (!context.mounted) return true;
      Navigator.pushReplacementNamed(context, '/home');
      return true;
    } catch (_) {
      _showError(context, 'AUTH.REGISTER_ERROR');
      return false;
    }
  }

  Future<void> logout(BuildContext context) async {
    try {
      await _ensureGoogleInit();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth.signOut();
    await ThemeController.instance.reset();
    // ignore: use_build_context_synchronously
    Navigator.pushReplacementNamed(context, "/login");
  }

  Future<void> changePasswordByEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> deleteUser(
    String email,
    String password,
    BuildContext context,
  ) async {
    try {
      final AuthCredential credential =
          isGoogleOnly
              ? await _googleCredential()
              : EmailAuthProvider.credential(email: email, password: password);
      await _auth.currentUser?.reauthenticateWithCredential(credential);
      await _database.deleteProfile();
      await _database.unlinkDecksUser(email);
      await _database.deleteUserDocument(email);
      await _auth.currentUser?.delete();
      await ThemeController.instance.reset();
      // ignore: use_build_context_synchronously
      Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      if (e is GoogleSignInException &&
          e.code == GoogleSignInExceptionCode.canceled) {
        return;
      }
      final snackBar = SnackBar(
        content: Text(
          translate(
            isGoogleOnly ? 'AUTH.GOOGLE_ERROR' : 'AUTH.PASSWORD_INVALID',
          ),
        ),
      );
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }
  }

  Future<void> updateUser(
    String userName,
    userEmail,
    String apiKey,
    BuildContext context,
  ) async {
    if (userName != _auth.currentUser?.displayName) {
      await _auth.currentUser?.updateDisplayName(userName);
      await _database.syncOwnerName(userEmail, userName);
      await _database.syncProfile(name: userName).catchError((_) {});
      final snackBar = SnackBar(content: Text(translate('AUTH.UPDATED_NAME')));
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    } else {
      final snackBar = SnackBar(
        content: Text(translate('AUTH.CURRENT_NAME_SAME')),
      );
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }

    var oldApiKey = await _database.getApiKey(userEmail);

    if (apiKey != oldApiKey) {
      final isApiKeyValid = await _database.updateApiKey(
        userEmail,
        apiKey.trim(),
      );

      if (isApiKeyValid) {
        final snackBar = SnackBar(
          content: Text(translate('AUTH.UPDATED_API_KEY')),
        );
        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(context).showSnackBar(snackBar);
      } else {
        final snackBar = SnackBar(
          content: Text(translate('AUTH.API_KEY_INVALID')),
        );
        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(context).showSnackBar(snackBar);
      }
    } else {
      final snackBar = SnackBar(
        content: Text(translate('AUTH.CURRENT_API_KEY_SAME')),
      );
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }

    // ignore: use_build_context_synchronously
    Navigator.pushReplacementNamed(context, '/user');
  }
}
