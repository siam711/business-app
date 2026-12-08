import 'package:business_app/features/reminders/domain/reminder_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('বাংলাদেশি নম্বর আন্তর্জাতিক ফরম্যাটে আসে', () {
    expect(normalizeBdPhone('01712345678'), '8801712345678');
    expect(normalizeBdPhone('+880 1712-345678'), '8801712345678');
    expect(normalizeBdPhone('০১৭১২৩৪৫৬৭৮'), '8801712345678');
  });

  test('ভুল নম্বর null', () {
    expect(normalizeBdPhone(null), isNull);
    expect(normalizeBdPhone(''), isNull);
    expect(normalizeBdPhone('12345'), isNull);
    expect(normalizeBdPhone('02123456789'), isNull);
  });

  test('বার্তায় নাম, দোকান ও টাকা থাকে', () {
    final m = reminderMessage(
        partyName: 'রহিম', businessName: 'আলীর দোকান', duePaisa: 150000);
    expect(m, contains('রহিম'));
    expect(m, contains('আলীর দোকান'));
    expect(m, contains('৳১,৫০০.০০'));
  });

  test('লিংকে বার্তা এনকোড হয়', () {
    final u = whatsappUri('8801712345678', 'হ্যালো ১ + ২');
    expect(u.host, 'wa.me');
    expect(u.path, '/8801712345678');
    expect(Uri.decodeComponent(u.query), 'text=হ্যালো ১ + ২');
    expect(smsUri('8801712345678', 'a b').toString(), contains('body=a%20b'));
  });
}
