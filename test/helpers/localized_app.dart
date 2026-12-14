import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> initTranslations() async {
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
}

class _Translations extends AssetLoader {
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(File('$path/$locale.json').readAsStringSync())
          as Map<String, dynamic>;
}

Widget localizedApp({required Widget home}) => EasyLocalization(
      supportedLocales: const [Locale('vi')],
      startLocale: const Locale('vi'),
      path: 'assets/translations',
      assetLoader: _Translations(),
      saveLocale: false,
      child: Builder(
          builder: (context) => MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                home: home,
              )),
    );
