import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:business_app/core/share/document_export.dart';
import 'package:business_app/core/share/document_preview_screen.dart';
import 'package:business_app/core/money/money_format.dart';
import 'package:business_app/features/business/application/business_providers.dart';
import 'package:business_app/features/business/domain/business.dart';
import 'package:business_app/features/dashboard/presentation/reports_page.dart';
import 'package:business_app/features/reports/application/reports_providers.dart';
import 'package:business_app/features/reports/presentation/report_document.dart';
import 'package:business_app/features/reports/domain/report.dart';
import 'package:business_app/features/sales/domain/sale.dart';
import 'package:business_app/features/sales/presentation/receipt_document.dart';
import 'package:business_app/features/cash/application/cash_providers.dart';
import 'package:business_app/features/purchases/application/purchases_providers.dart';
import 'package:business_app/features/sales/application/sales_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_reports.dart';
import 'fakes/fake_sales_cash.dart';

Future<Uint8List> _png(int w, int h) async {
  final rec = ui.PictureRecorder();
  ui.Canvas(rec).drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFFE2126D));
  final img = await rec.endRecording().toImage(w, h);
  return (await img.toByteData(format: ui.ImageByteFormat.png))!
      .buffer
      .asUint8List();
}

bool _isPng(Uint8List b) =>
    b.length > 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47;

final _sale = Sale(
  id: 'abcdef123456',
  partyName: 'রহিম',
  totalPaisa: 30000,
  paidPaisa: 10000,
  status: SaleStatus.confirmed,
  createdAt: DateTime(2026, 12, 7, 15),
  items: const [
    SaleItem(
        productId: 'p',
        productName: 'চাল',
        qtyMilli: 2500,
        unitPricePaisa: 12000,
        linePaisa: 30000,
        lineCostPaisa: 25000),
  ],
);

const _biz = Business(
    id: 'b1', ownerName: 'আলী', name: 'আলীর দোকান', type: BusinessType.grocery);

void main() {
  testWidgets('লম্বা ছবি A4 পাতায় ভাগ হয় ও PDF হয়', (t) async {
    await t.runAsync(() async {
      final pages = await splitToA4Pages(await _png(100, 500));
      expect(pages.length, 4); // ৫০০ / ১৪১
      for (final p in pages) {
        expect(_isPng(p), isTrue);
        final img = (await (await ui.instantiateImageCodec(p)).getNextFrame()).image;
        expect(img.width, 100);
        expect(img.height, 141); // সব পাতা A4 অনুপাতে
      }
      final pdf = await buildPdf(pages);
      expect(String.fromCharCodes(pdf.sublist(0, 5)), '%PDF-');
    });
  });

  testWidgets('রসিদে নাম, পণ্য, মোট ও বাকি আছে', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: ReceiptDocument(businessName: 'আলীর দোকান', sale: _sale)))));
    expect(find.text('আলীর দোকান'), findsOneWidget);
    expect(find.text('ক্রেতা: রহিম'), findsOneWidget);
    expect(find.text('চাল'), findsOneWidget);
    expect(find.text('৳৩০০.০০'), findsWidgets); // মোট ও লাইন
    expect(find.text('৳২০০.০০'), findsOneWidget); // বাকি
    expect(find.text('— বাতিল —'), findsNothing);
  });

  testWidgets('ছবি শেয়ার: PNG ফাইল শেয়ারে যায়', (t) async {
    final shared = <(Uint8List, String, String)>[];
    await t.pumpWidget(ProviderScope(
      overrides: [
        fileSharerProvider.overrideWithValue((b, n, m) async {
          shared.add((b, n, m));
          return true;
        }),
      ],
      child: MaterialApp(
        home: DocumentPreviewScreen(
          title: 'রসিদ',
          docWidth: ReceiptDocument.width,
          fileBase: 'khatazo-receipt-abcdef12',
          document: ReceiptDocument(businessName: 'আলীর দোকান', sale: _sale),
        ),
      ),
    ));
    expect(find.text('PDF শেয়ার'), findsNothing); // রসিদে PDF নেই
    await t.runAsync(() async {
      await t.tap(find.text('ছবি শেয়ার'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await t.pump();
    expect(shared, hasLength(1));
    expect(shared.single.$2, 'khatazo-receipt-abcdef12.png');
    expect(shared.single.$3, 'image/png');
    expect(_isPng(shared.single.$1), isTrue);
  });

  testWidgets('শেয়ার মেনু না খুললে ত্রুটি দেখায়', (t) async {
    await t.pumpWidget(ProviderScope(
      overrides: [
        fileSharerProvider.overrideWithValue((b, n, m) async => false),
      ],
      child: MaterialApp(
        home: DocumentPreviewScreen(
          title: 'রসিদ',
          docWidth: ReceiptDocument.width,
          fileBase: 'x',
          document: ReceiptDocument(businessName: 'আলীর দোকান', sale: _sale),
        ),
      ),
    ));
    await t.runAsync(() async {
      await t.tap(find.text('ছবি শেয়ার'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await t.pump();
    expect(find.textContaining('শেয়ার মেনু খোলা যায়নি'), findsOneWidget);
  });

  group('মাস ও বছরের রিপোর্ট', () {
    Future<void> open(WidgetTester t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(ProviderScope(
        overrides: [
          reportsRepositoryProvider.overrideWithValue(FakeReportsRepository()),
          myBusinessProvider.overrideWith((ref) async => _biz),
          salesRepositoryProvider.overrideWithValue(FakeSalesRepository()),
          purchasesRepositoryProvider.overrideWithValue(FakePurchasesRepository()),
          cashRepositoryProvider.overrideWithValue(FakeCashRepository()),
        ],
        child: const MaterialApp(home: ReportsPage()),
      ));
      await t.pumpAndSettle();
    }

    testWidgets('মাস: চলতি মাসের লেবেল, আগের মাসে যাওয়া যায়, সামনে যাওয়া যায় না',
        (t) async {
      await open(t);
      await t.tap(find.text('মাস'));
      await t.pumpAndSettle();
      final n = DateTime.now();
      final label = '${banglaMonths[n.month - 1]} ${toBanglaDigits('${n.year}')}';
      expect(find.text(label), findsOneWidget);
      final next = t.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_right));
      expect(next.onPressed, isNull);
      await t.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
      await t.pumpAndSettle();
      expect(find.text(label), findsNothing);
      final next2 = t.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_right));
      expect(next2.onPressed, isNotNull);
    });

    testWidgets('মাস: PDF/ছবি বোতামে প্রিভিউ খোলে, PDF শেয়ারও আছে', (t) async {
      await open(t);
      await t.tap(find.text('মাস'));
      await t.pumpAndSettle();
      await t.tap(find.text('PDF / ছবি করুন'));
      await t.pumpAndSettle();
      expect(find.text('PDF শেয়ার'), findsOneWidget);
      expect(find.text('ছবি শেয়ার'), findsOneWidget);
      expect(find.text('আলীর দোকান'), findsOneWidget);
    });

    testWidgets('বছর: বছরের লেবেল ও মোট দেখায়', (t) async {
      await open(t);
      await t.tap(find.text('বছর'));
      await t.pumpAndSettle();
      expect(find.text(toBanglaDigits('${DateTime.now().year}')), findsOneWidget);
      expect(find.text('৳৫,০০০.০০'), findsWidgets);
    });
  });

  testWidgets('PDF শেয়ারে সত্যিকারের PDF যায়', (t) async {
    final shared = <(Uint8List, String, String)>[];
    await t.pumpWidget(ProviderScope(
      overrides: [
        fileSharerProvider.overrideWithValue((b, n, m) async {
          shared.add((b, n, m));
          return true;
        }),
      ],
      child: MaterialApp(
        home: DocumentPreviewScreen(
          title: 'রিপোর্ট',
          docWidth: ReportDocument.width,
          fileBase: 'khatazo-report-2026-12',
          allowPdf: true,
          document: ReportDocument(
            businessName: 'আলীর দোকান',
            title: 'মাসিক রিপোর্ট',
            rowsHeader: 'তারিখ',
            totals: ReportTotals([DayReport(day: DateTime(2026, 12, 7), salesPaisa: 100000)]),
            rows: [
              ReportRowData('৭/১২',
                  ReportTotals([DayReport(day: DateTime(2026, 12, 7), salesPaisa: 100000)])),
            ],
          ),
        ),
      ),
    ));
    await t.runAsync(() async {
      await t.tap(find.text('PDF শেয়ার'));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await t.pump();
    expect(shared, hasLength(1));
    expect(shared.single.$2, 'khatazo-report-2026-12.pdf');
    expect(shared.single.$3, 'application/pdf');
    expect(String.fromCharCodes(shared.single.$1.sublist(0, 5)), '%PDF-');
  });
}
