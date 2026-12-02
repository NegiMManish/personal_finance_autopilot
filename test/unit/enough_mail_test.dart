import 'package:flutter_test/flutter_test.dart';
import 'package:enough_mail/enough_mail.dart';

void main() {
  test('enough_mail ImapClient initializes', () {
    final client = ImapClient(isLogEnabled: false);
    expect(client.isLoggedIn, false);
    expect(client.isConnected, false);
  });
}
