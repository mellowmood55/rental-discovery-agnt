import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nyumba_find/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.loadFromString(
      envString: '''
SUPABASE_URL=https://YOUR_PROJECT.supabase.co
SUPABASE_ANON_KEY=your-anon-key
''',
    );
  });

  testWidgets('App boots to phone auth when Supabase is not configured',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: NyumbaFindApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('NyumbaFind'), findsWidgets);
    expect(find.textContaining('no agencies'), findsOneWidget);
  });
}
