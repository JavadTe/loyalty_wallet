import 'dart:async';

import 'package:loyalty_wallet/logo_key_checker.dart';

/// Answers key checks without any network, so tests stay offline.
class FakeKeyChecker implements LogoKeyChecker {
  KeyCheckResult result;

  /// When set, the answer is held back until this completes.
  Completer<void>? hold;

  final List<String> checkedKeys = [];

  FakeKeyChecker({this.result = KeyCheckResult.works, this.hold});

  @override
  Future<KeyCheckResult> check(String key) async {
    checkedKeys.add(key);
    await hold?.future;
    return result;
  }
}
