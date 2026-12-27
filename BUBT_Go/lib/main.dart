import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:bubt_go/constants/go_theme.dart';
import 'package:bubt_go/firebase_options.dart';
import 'package:bubt_go/screens/home_screen.dart';

Future<void> main() async { 
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FlutterForegroundTask.initCommunicationPort();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent, 
    statusBarIconBrightness: Brightness.dark, 
    systemNavigationBarColor: Colors.transparent, 
    systemNavigationBarIconBrightness: Brightness.dark, 
  ));

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  runApp(const BUBTGoApp());
}

class BUBTGoApp extends StatelessWidget {
  const BUBTGoApp({super.key, this.home});

  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return WithForegroundTask(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'BUBT Go',
        theme: GoTheme.lightTheme,
        home: home ?? const HomeScreen(),
      ),
    );
  }
}