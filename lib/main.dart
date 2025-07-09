import 'dart:async';
import 'dart:convert';
import 'package:dissau_automatic/src/pages/main/home_page.dart';
import 'package:dissau_automatic/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:dissau_automatic/src/pages/auth/login_page.dart';
import 'package:dissau_automatic/src/preferencias_usuarios/preferencias_usuario.dart';
import 'src/bloc/provider.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'src/routes/app_navigation.dart';
import 'src/routes/routes.dart';

const String appVersion = "1.1.0";
const String versionCheckUrl = "https://app.jump2bot.com/app/verify-version";
const String updateUrl = "https://www.jump2bot.com/app";

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  await initializeService(); // Inicializa el servicio y solicita permisos
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  await PreferenciasUsuario().ensureInitialized();

  Stripe.publishableKey = Stripe_Public_key;

  Future.delayed(const Duration(seconds: 3), () {
    FlutterNativeSplash.remove();
  });

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Provider(
      child: MaterialApp(
        title: 'Dissau Automatic',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Poppins'),
        home: VersionCheckScreen(),
        routes: getRutas(),
      ),
    );
  }
}

class VersionCheckScreen extends StatefulWidget {
  @override
  _VersionCheckScreenState createState() => _VersionCheckScreenState();
}

class _VersionCheckScreenState extends State<VersionCheckScreen> {
  @override
  void initState() {
    super.initState();
    _checkVersion();
  }

  Future<void> _checkVersion() async {
    try {
      final response = await http
          .get(Uri.parse(versionCheckUrl))
          .timeout(Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if ((data['latest_version'] != appVersion) & data['force_update']) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => UpdateScreen()),
          );
        } else {
          _navigateToMain();
        }
      } else {
        _showErrorScreen();
      }
    } catch (e) {
      _showErrorScreen();
    }
  }

  void _navigateToMain() {
    final prefs = PreferenciasUsuario();
    final initialRoute = prefs.token.isEmpty ? LoginPage() : AppNavigation();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => initialRoute),
    );
  }

  void _showErrorScreen() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => ErrorScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF25253A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/jump2bot_white.png', width: 150),
            SizedBox(height: 30),
            const Text(
              "Desarrollado por Dissau",
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            SizedBox(height: 40),
            CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class ErrorScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF25253A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error, color: Colors.red, size: 120),
            const SizedBox(height: 50),
            const Text("Error de conexión",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w900,
                )),
            SizedBox(height: 30),
            const Text(
                "Verifique su conexión a internet. Si el problema continua contacte a soporte ",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.normal,
                ),
                textAlign: TextAlign.center),
            SizedBox(height: 50),
            Container(
                margin: EdgeInsets.only(top: 50),
                width: 320.0,
                height: 52.0,
                decoration: BoxDecoration(
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0xFF372781),
                          blurRadius: 20.0,
                          offset: Offset(0.0, 8.0))
                    ],
                    borderRadius: BorderRadius.circular(50.0),
                    color: Color(0xFF1D88E6)),
                child: TextButton(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (context) => VersionCheckScreen()),
                  ),
                  child: const Text(
                    "Reintentar",
                    style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Poppins',
                        fontSize: 18.0,
                        fontWeight: FontWeight.bold),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class UpdateScreen extends StatelessWidget {
  void _launchUpdateUrl() async {
    if (await canLaunch(updateUrl)) {
      await launch(updateUrl);
    } else {
      print("No se pudo abrir la URL de actualización");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF25253A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.system_update, color: Colors.white, size: 80),
            SizedBox(height: 20),
            Text("Nueva versión disponible",
                style: TextStyle(color: Colors.white, fontSize: 18)),
            SizedBox(height: 10),
            Text("Por favor, actualiza para continuar",
                style: TextStyle(color: Colors.white70)),
            SizedBox(height: 20),
            Container(
                margin: EdgeInsets.only(top: 50),
                width: 320.0,
                height: 52.0,
                decoration: BoxDecoration(
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0xFF372781),
                          blurRadius: 20.0,
                          offset: Offset(0.0, 8.0))
                    ],
                    borderRadius: BorderRadius.circular(50.0),
                    color: Color(0xFF1D88E6)),
                child: TextButton(
                  onPressed: _launchUpdateUrl,
                  child: const Text(
                    "Actualizar",
                    style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Poppins',
                        fontSize: 18.0,
                        fontWeight: FontWeight.bold),
                  ),
                ))
          ],
        ),
      ),
    );
  }
}
