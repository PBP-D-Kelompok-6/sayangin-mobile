import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'auth/auth_provider.dart';
import 'main/screens/home_page.dart';
import 'shared/app_colors.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<CookieRequest>(
          create: (_) =>
              CookieRequest(), // satu sesi login untuk seluruh aplikasi
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) =>
              AuthProvider(context.read<CookieRequest>())..initialize(),
        ),
      ],
      child: MaterialApp(
        title: 'Sayangin',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.maroon,
            surface: AppColors.paper,
          ),
          scaffoldBackgroundColor: AppColors.paper,
        ),
        home: const MainNavigationPage(),
      ),
    );
  }
}
