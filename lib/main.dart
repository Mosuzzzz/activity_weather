import 'package:flutter/material.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/activity_database.dart';
import 'screens/activity_list_page.dart';
import 'state/activity_store.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  await Supabase.initialize(url: url, publishableKey: key);

  final auth = Supabase.instance.client.auth;
  final store = ActivityStore(
    db: await openActivityDatabase(),
    // user_id มาจาก session ของ Supabase Auth เท่านั้น
    currentUserId: () => auth.currentUser?.id,
  );
  // โหลดรายการใหม่ทุกครั้งที่ login / logout (รวมถึงตอนเปิดแอปที่มี session เดิม)
  auth.onAuthStateChange.listen((_) => store.load());

  runApp(MyApp(store: store));
}


class MyApp extends StatelessWidget {
  const MyApp({super.key, this.store});

  final ActivityStore? store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Activity Weather',
      home: ActivityListPage(store: store),
    );
  }
}
