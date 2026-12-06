import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/password_field.dart';
import 'package:forgebase/utils/_auth_services.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/language.dart';
import 'package:forgebase/utils/translate.dart';

class EditUserPage extends StatefulWidget {
  const EditUserPage({super.key});

  @override
  State<EditUserPage> createState() => _EditUserPageState();
}

class _EditUserPageState extends State<EditUserPage> {
  User? user = FirebaseAuth.instance.currentUser;
  final AuthService authService = AuthService();
  final database = FirebaseColletion();

  var txtApiKey = TextEditingController();
  String selectedLanguage = defaultLanguageCode;

  @override
  void initState() {
    super.initState();

    if (user != null) {
      database.getApiKey(user!.email!).then((value) {
        if (!mounted) return;
        setState(() {
          txtApiKey.text = value;
        });
      });
      database.getUserLanguage(user!.email!).then((value) {
        if (!mounted) return;
        setState(() {
          selectedLanguage = value;
        });
        context.setLocale(localeFromLanguageCode(value));
      });
    }
  }

  bool _isSyncing = false;
  String? _syncProgress;

  Future<void> _syncDecks() async {
    setState(() {
      _isSyncing = true;
      _syncProgress = translate(
        'EDIT_USER.SYNC_FETCHING',
        namedArgs: {'count': '0'},
      );
    });

    DeckSyncResult result;
    try {
      result = await database.syncDoK(
        user!.email!,
        onFetch: (count) {
          if (!mounted) return;
          setState(() {
            _syncProgress = translate(
              'EDIT_USER.SYNC_FETCHING',
              namedArgs: {'count': count.toString()},
            );
          });
        },
        onProgress: (done, total) {
          if (!mounted) return;
          setState(() {
            _syncProgress = translate(
              'EDIT_USER.SYNC_PROGRESS',
              namedArgs: {'done': done.toString(), 'total': total.toString()},
            );
          });
        },
      );
    } catch (_) {
      result = DeckSyncResult()..status = 0;
    }

    if (!mounted) return;
    setState(() => _isSyncing = false);

    if (result.status == 200) {
      _showSyncSummary(result);
    } else {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(_syncErrorMessage(result.status))),
        );
    }
  }

  String _syncErrorMessage(int status) {
    switch (status) {
      case 401:
        return translate('EDIT_USER.SYNC_ERROR_API_KEY');
      case 429:
        return translate('EDIT_USER.SYNC_ERROR_RATE_LIMIT');
      case 0:
        return translate('EDIT_USER.SYNC_ERROR_NETWORK');
      default:
        return translate(
          'EDIT_USER.SYNC_ERROR_STATUS',
          namedArgs: {'status': status.toString()},
        );
    }
  }

  void _showSyncSummary(DeckSyncResult result) {
    Widget line(IconData icon, String key, int count) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                translate(key, namedArgs: {'count': count.toString()}),
              ),
            ),
          ],
        ),
      );
    }

    final lines = <Widget>[
      if (result.added > 0)
        line(Icons.add_circle_outline, 'EDIT_USER.SYNC_ADDED', result.added),
      if (result.claimed > 0)
        line(
          Icons.inventory_2_outlined,
          'EDIT_USER.SYNC_CLAIMED',
          result.claimed,
        ),
      if (result.updated > 0)
        line(Icons.sync, 'EDIT_USER.SYNC_UPDATED', result.updated),
      if (result.unchanged > 0)
        line(
          Icons.check_circle_outline,
          'EDIT_USER.SYNC_UNCHANGED',
          result.unchanged,
        ),
      if (result.ownedByOthers.isNotEmpty) ...[
        line(
          Icons.block,
          'EDIT_USER.SYNC_OWNED_BY_OTHERS',
          result.ownedByOthers.length,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 28),
          child: Text(result.ownedByOthers.join('\n')),
        ),
      ],
      if (result.failed > 0)
        line(Icons.error_outline, 'EDIT_USER.SYNC_FAILED', result.failed),
    ];

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(translate('EDIT_USER.SYNC_DONE_TITLE')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children:
                    result.total == 0
                        ? [Text(translate('EDIT_USER.SYNC_NO_DECKS'))]
                        : lines,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(translate('COMMON.CLOSE')),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var txtUserEmail = TextEditingController(text: user?.email);
    var txtUserName = TextEditingController(text: user?.displayName ?? '');
    var txtUserPassword = TextEditingController();

    return Scaffold(
      body: SingleChildScrollView(
        child: Stack(
          children: [
            CustomBackground(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 16,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(height: 80),
                  Text('${user?.displayName}', style: TextStyle(fontSize: 20)),
                  TextField(
                    controller: txtUserName,
                    decoration: InputDecoration(
                      label: Text(translate('AUTH.USERNAME')),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                  PasswordField(
                    controller: txtApiKey,
                    decoration: InputDecoration(
                      label: Text(translate('AUTH.API_KEY')),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                  if (authService.hasPasswordProvider)
                  ElevatedButton(
                    onPressed:
                        () => showDialog(
                          context: context,
                          builder:
                              (context) => AlertDialog(
                                title: Text(translate('AUTH.ENTER_USER_EMAIL')),
                                actions: [
                                  TextField(
                                    controller: txtUserEmail,
                                    decoration: InputDecoration(
                                      label: Text(translate('AUTH.USER_EMAIL')),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(22),
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed:
                                            () => authService
                                                .changePasswordByEmail(
                                                  txtUserEmail.text,
                                                ),
                                        child: Text(translate('COMMON.SEND')),
                                      ),
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: Text(translate('COMMON.CLOSE')),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                        ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, 60),
                    ),
                    child: Text(
                      translate('EDIT_USER.CHANGE_PASSWORD'),
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                  ElevatedButton(
                    onPressed:
                        () => database.uploadUserImage(user!.email!, context),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, 60),
                    ),
                    child: Text(
                      translate('EDIT_USER.CHANGE_IMAGE'),
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _isSyncing ? null : _syncDecks,
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, 60),
                      backgroundColor: Color.fromARGB(0, 255, 255, 255),
                      shadowColor: Color.fromARGB(0, 255, 255, 255),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        if (_isSyncing)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Icon(Icons.sync_rounded),
                        Flexible(
                          child: Text(
                            _isSyncing
                                ? (_syncProgress ?? '')
                                : translate('EDIT_USER.SYNC_DECKS_WITH_DOK'),
                            style: TextStyle(fontSize: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => authService.logout(context),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, 60),
                      backgroundColor: Color.fromARGB(0, 255, 255, 255),
                      shadowColor: Color.fromARGB(0, 255, 255, 255),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(Icons.logout),
                        Text(
                          translate('EDIT_USER.LOGOUT'),
                          style: TextStyle(fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed:
                        () => showDialog(
                          context: context,
                          builder:
                              (context) => AlertDialog(
                                title: Text(
                                  translate('EDIT_USER.CONFIRM_DELETE_ACCOUNT'),
                                ),
                                actions: [
                                  if (!authService.isGoogleOnly)
                                    PasswordField(
                                      controller: txtUserPassword,
                                      decoration: InputDecoration(
                                        label: Text(translate('AUTH.PASSWORD')),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            22,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed:
                                            () => {
                                              authService.deleteUser(
                                                user!.email!,
                                                txtUserPassword.text,
                                                context,
                                              ),
                                            },
                                        child: Text(translate('COMMON.DELETE')),
                                      ),
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: Text(translate('COMMON.CLOSE')),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                        ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, 60),
                      backgroundColor: Color.fromARGB(0, 255, 255, 255),
                      shadowColor: Color.fromARGB(0, 255, 255, 255),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(Icons.delete_forever_outlined),
                        Text(
                          translate('EDIT_USER.DELETE_ACCOUNT'),
                          style: TextStyle(fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                  Container(height: 50),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      ElevatedButton(
                        onPressed:
                            () => authService.updateUser(
                              txtUserName.text,
                              user?.email,
                              txtApiKey.text,
                              context,
                            ),
                        child: Text(translate('COMMON.SAVE')),
                      ),
                      ElevatedButton(
                        onPressed:
                            () => Navigator.pushReplacementNamed(
                              context,
                              '/user',
                            ),
                        child: Text(translate('COMMON.BACK')),
                      ),
                    ],
                  ),
                  Container(height: 150),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
