import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'card_share.dart';
import 'loyalty_card.dart';

/// Saves backup [bytes] where the person chooses. Returns false if they
/// cancel. Tests pass a fake one.
typedef BackupSaver = Future<bool> Function(String fileName, Uint8List bytes);

/// A backup is the same encrypted file as a shared one, saved straight to a
/// place the person picks, so it does not need the share sheet.
Future<bool> saveBackupFile(String fileName, Uint8List bytes) async {
  final saved = await FilePicker.saveFile(
    dialogTitle: 'Save backup',
    fileName: fileName,
    bytes: bytes,
  );

  return saved != null;
}

/// The name for a backup made on [when], for example
/// `loyalty-wallet-backup-2026-12-31.lwallet`.
String backupFileName(DateTime when) {
  String two(int value) => value.toString().padLeft(2, '0');

  return 'loyalty-wallet-backup-${when.year}-${two(when.month)}-'
      '${two(when.day)}.${CardShareCodec.fileExtension}';
}

/// Encrypts [cards] with [passphrase] and hands the file to [saver]. Returns
/// true when it was saved, false when the person cancelled the save.
Future<bool> createBackup({
  required List<LoyaltyCard> cards,
  required String passphrase,
  required DateTime now,
  required BackupSaver saver,
  int iterations = CardShareCodec.defaultIterations,
  bool useIsolate = true,
}) async {
  final bytes = await CardShareCodec.encode(
    cards,
    passphrase,
    iterations: iterations,
    useIsolate: useIsolate,
  );

  return saver(backupFileName(now), bytes);
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// A plain-words line about the last backup.
String lastBackupLabel(DateTime? last, DateTime now) {
  if (last == null) return 'Not backed up yet';

  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(last.year, last.month, last.day)).inDays;

  if (days <= 0) return 'Last backed up today';
  if (days == 1) return 'Last backed up yesterday';
  if (days < 30) return 'Last backed up $days days ago';

  return 'Last backed up on ${last.day} ${_months[last.month - 1]} ${last.year}';
}

/// How many days can pass before the home screen suggests a new backup.
const backupReminderAfterDays = 30;

/// How many days "Remind me later" waits.
const backupSnoozeDays = 7;

/// Whether to show the backup reminder on the home screen: the reminder is on,
/// there are cards to lose, and there has never been a backup or the last one
/// is old. "Remind me later" hides it until [snoozedUntil].
bool shouldRemindBackup({
  required bool enabled,
  required int cardCount,
  required DateTime? lastBackup,
  required DateTime? snoozedUntil,
  required DateTime now,
}) {
  if (!enabled || cardCount == 0) return false;

  if (snoozedUntil != null && now.isBefore(snoozedUntil)) return false;

  if (lastBackup == null) return true;

  return now.difference(lastBackup).inDays >= backupReminderAfterDays;
}

/// The words of the reminder.
String backupReminderText(DateTime? lastBackup) {
  if (lastBackup == null) {
    return 'You have not backed up your cards. A backup keeps them safe if '
        'you lose or reset your phone.';
  }

  return 'It has been a while since your last backup. A new one keeps your '
      'latest cards safe.';
}
