import 'package:dissau_automatic/main.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    setState(() {
      _version = 'Versión ${appVersion}';
    });
  }

  void _onUpdate() {
    Fluttertoast.showToast(
      msg: "Próximamente, para futuras actualizaciones",
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.TOP,
      timeInSecForIosWeb: 1,
      backgroundColor: Colors.amber,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  void _onSupport(BuildContext context) {
    Navigator.pushNamed(context, '/profile/support');
  }

  void _onAbout(BuildContext context) {
    Navigator.pushNamed(context, '/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 0.6,
            stops: [0.3, 1.0],
            colors: [
              Color(0xFF372781),
              Color(0xFF25253A),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 30),
              Container(
                color: const Color.fromARGB(235, 11, 11, 28),
                padding: const EdgeInsets.only(top: 20, left: 50, right: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Configuración',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Container(
                      height: 450,
                      child: ListView(
                        children: [
                          _SettingsTile(
                            title: 'Configuración de la aplicación',
                            subtitle: 'Idioma, Modo Oscuro, etc',
                            onTap: _onUpdate,
                          ),
                          _SettingsTile(
                            title: 'Mi Cuenta',
                            subtitle: 'Contraseña, suscripción, etc',
                            onTap: () {
                              Navigator.pushNamed(context, '/profile/account');
                            },
                          ),
                          _SettingsTile(
                            title: 'Sobre Nosotros',
                            subtitle: '¿Quiénes somos?',
                            onTap: () {
                              Navigator.pushNamed(context, '/profile/about');
                            },
                          ),
                          _SettingsTile(
                            title: 'Soporte',
                            subtitle: '¿Cómo podemos ayudarte?',
                            onTap: () {
                              Navigator.pushNamed(context, '/profile/support');
                            },
                          ),
                          _SettingsTile(
                            title: 'Recomendar a un amigo',
                            subtitle: 'Invita a amigos y recibe meses gratis',
                            onTap: _onUpdate,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: Text(
                        _version,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 13,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    Key? key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 88,
      child: Column(
        children: [
          const Divider(color: Colors.white24),
          ListTile(
            onTap: onTap,
            contentPadding: const EdgeInsets.symmetric(vertical: -4.0),
            title: Text(
              title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              subtitle,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w100),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
