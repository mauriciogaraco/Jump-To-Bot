import 'dart:io';
import 'dart:ui';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dissau_automatic/providers/subscription_model.dart';
import 'package:dissau_automatic/providers/user_provider.dart';
import 'package:dissau_automatic/src/bloc/login_bloc.dart';
import 'package:dissau_automatic/src/bloc/provider.dart';
import 'package:dissau_automatic/src/preferencias_usuarios/preferencias_usuario.dart';
import 'package:dissau_automatic/src/utils/utils.dart';
import 'package:dissau_automatic/src/widgets/animations/radar_effect.dart';
import 'package:dissau_automatic/src/widgets/btn.dart';
import 'package:dissau_automatic/src/widgets/chat_form_whith_help.dart';
import 'package:dissau_automatic/src/widgets/form_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:permission_handler/permission_handler.dart';
import 'package:readsms/readsms.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> requestPermissions() async {
  await [
    Permission.notification,
    Permission.accessNotificationPolicy,
    Permission.sms,
  ].request();
}

Future<void> initializeService() async {
  final _pref = PreferenciasUsuario();
  await _pref
      .ensureInitialized(); // Asegura que las preferencias se inicialicen correctamente

  final service = FlutterBackgroundService();
  await requestPermissions();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'my_foreground',
    'MY FOREGROUND SERVICE',
    description: 'This channel is used for important notifications.',
    importance: Importance.low,
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  if (Platform.isIOS || Platform.isAndroid) {
    await flutterLocalNotificationsPlugin.initialize(
      const InitializationSettings(
        iOS: DarwinInitializationSettings(),
        android: AndroidInitializationSettings('ic_bg_service_small'),
      ),
    );
  }

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'my_foreground',
      initialNotificationTitle: "Sms service",
      initialNotificationContent: 'Initializing',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();

  SharedPreferences preferences = await SharedPreferences.getInstance();
  await preferences.reload();

  return true;
}

Timer? _notificationTimer; // Declara un temporizador global

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  final _pref = PreferenciasUsuario();
  await _pref.ensureInitialized();
  final _plugin = Readsms();
  _plugin.read();
  _plugin.smsStream.listen((e) async {
    print("========  ${_pref.isConnected}");
    onSmsReceived(e);
  });

  // Leer el estado de conexión directamente de SharedPreferences

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });

    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });
  _notificationTimer =
      Timer.periodic(const Duration(seconds: 1), (timer) async {
    if (service is AndroidServiceInstance && _pref.isConnected) {
      flutterLocalNotificationsPlugin.show(
        888,
        "Dissau automatic",
        'Sms service',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'my_foreground',
            'MY FOREGROUND SERVICE',
            icon: 'ic_bg_service_small',
            ongoing: true,
          ),
        ),
      );

      service.setForegroundNotificationInfo(
        title: "Dissau sms service",
        content: "Service is alive",
      );
    } else {
      timer.cancel();
      await _disableNotifications();
      service.stopSelf();
    }
  });
}

Future<void> startService() async {
  final _pref = PreferenciasUsuario();
  await _pref.ensureInitialized();
  final service = FlutterBackgroundService();
  // Aquí puedes implementar el inicio del servicio en segundo plano.
  // Si estás usando una librería, asegúrate de configurarla aquí.

  await service.startService();
}

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();
Future<void> _disableNotifications() async {
  // Detener el servicio de notificaciones si está corriendo
  // Remueve todas las notificaciones activas
  await flutterLocalNotificationsPlugin.cancel(888);
}

void disconnectService() async {
  final _pref = new PreferenciasUsuario();
  _pref.resetIsConnected();

  if (_notificationTimer != null) {
    _notificationTimer!.cancel();
    _notificationTimer = null;
  }

  final service = FlutterBackgroundService();
  if (await service.isRunning()) {
    service.invoke("stopService");
  }

  await _disableNotifications();
}

String textSms = "";

void onSmsReceived(SMS sms) async {
  final DateFormat formatter = DateFormat('dd/MM/yyyy - HH:mm');
  String formattedDate = formatter.format(sms.timeReceived);

  String smsToSend = "${sms.sender}:\n${sms.body}\n\n$formattedDate";
  textSms = smsToSend;

  SharedPreferences prefs = await SharedPreferences.getInstance();

  // Guardar el SMS en SharedPreferences (opcional)
  List<String> log = prefs.getStringList('sms_log') ?? [];
  log.add(smsToSend);
  await prefs.setStringList('sms_log', log);

  // Enviar a Telegram si las condiciones se cumplen
  final _pref = PreferenciasUsuario();
  await _pref.ensureInitialized(); // Espera a la inicialización completa

  if (_pref.chatIdUser.isNotEmpty) {
    sendMessageToTelegram(smsToSend, _pref.botToken, _pref.chatIdUser);
  }
}

Future<void> sendMessageToTelegram(
    String message, String botToken, String chatId) async {
  final String apiUrl = 'https://api.telegram.org/bot$botToken/sendMessage';

  final Map<String, dynamic> messageData = {
    'chat_id': chatId,
    'text': message,
  };

  final response = await http.post(
    Uri.parse(apiUrl),
    headers: {'Content-Type': 'application/json'},
    body: json.encode(messageData),
  );

  if (response.statusCode == 200) {
    print('Mensaje enviado a Telegram: $message');
  } else {
    print('Error al enviar el mensaje: ${response.statusCode}');
  }
}

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _SmsPageState();
}

class _SmsPageState extends State<HomePage> {
  //String botToken = '6664921519:AAESkD025zmDyB9Z8fh87n1sSRDYyX1pmGo';
  String botToken = "";
  // final String chatId = '-4179106964'; // Asegúrate de que este ID sea correcto
  final _pref = new PreferenciasUsuario();
  final userProvider = new UserProvider();
  bool isAdvancedMode = false;
  final usuario = PreferenciasUsuario().user;
  final subscriptionCache = PreferenciasUsuario().subscription;
  String smsToSend = "";
  // Inicializado desde preferencias
  bool isEditing = false;
  bool isSaving = false;
  bool isConnected = false;
  bool isFetching = false; // Variable para controlar el estado de la solicitud

  @override
  void initState() {
    super.initState();
    _loadConnectionStatus();
  }

  Future<void> _loadConnectionStatus() async {
    final service = FlutterBackgroundService();
    var isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    }
  }

  Future<bool> getPermission() async {
    if (await Permission.sms.status == PermissionStatus.granted) {
      return true;
    } else {
      if (await Permission.sms.request() == PermissionStatus.granted) {
        return true;
      } else {
        return false;
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  void onTest() {
    final DateFormat formatter = DateFormat('dd/MM/yyyy - HH:mm');
    String formattedDate = formatter.format(DateTime.now());
    setState(() {
      smsToSend =
          "${"Test"}:\n${"service is alive"}\n\n$formattedDate"; // Usa formattedDate aquí
    });
    if (_pref.chatIdUser.isNotEmpty && isConnected) {
      sendMessageToTelegram(smsToSend, _pref.botToken, _pref.chatIdUser);
    }
  }

// Función para verificar la suscripción
  Future<bool> verificarSuscripcion(int userId) async {
    final deviceInfo = DeviceInfoPlugin();
    AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
    final deviceId = androidInfo.id;

    final url = Uri.parse(
        '${URl_Server}subscription/verify'); // Cambia la URL según sea necesario

    try {
      // Realizamos la solicitud POST con el userId y deviceId en el body
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userId': userId, 'deviceId': deviceId}),
      );
      if (response.statusCode == 200) {
        // Parseamos la respuesta del servidor
        final data = jsonDecode(response.body);

        final subscription = data['subscription'];
        if (subscription != null) {
          final newSubscription = SubscriptionModel.fromJson(subscription);

          // Actualizamos la suscripción en el almacenamiento local
          await _pref.updateSubscriptionInStorage(newSubscription);
        }

        // Mostramos un Toast verde y retornamos true
        Fluttertoast.showToast(
          msg: data['message'],
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.TOP,
          timeInSecForIosWeb: 1,
          backgroundColor: Colors.green,
          textColor: Colors.white,
          fontSize: 16.0,
        );

        return true; // Suscripción válida
      } else {
        // Si el estado de la respuesta no es 200, mostramos el error
        final errorData = jsonDecode(response.body);
        Fluttertoast.showToast(
          msg: errorData['error'] ??
              'Ocurrió un error al verificar la suscripción.',
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.TOP,
          timeInSecForIosWeb: 1,
          backgroundColor: Colors.red,
          textColor: Colors.white,
          fontSize: 16.0,
        );

        return false; // Error al verificar la suscripción
      }
    } catch (error) {
      print("error ============== ========== ${error}");
      // Si ocurre algún error en la solicitud
      Fluttertoast.showToast(
        msg: "Ocurrió un error al verificar la suscripción.",
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.TOP,
        timeInSecForIosWeb: 1,
        backgroundColor: Colors.red,
        textColor: Colors.white,
        fontSize: 16.0,
      );
      return false; // Error de red o de solicitud
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(body: _placeholder()),
    );
  }

  Widget _placeholder() {
    final bloc = Provider.of(context);

    return Stack(
      children: [
        // Imagen de fondo
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              colors: [
                Color(0xFF372781), // Color principal (centro)
                Color(0xFF25253A), // Color de fondo (extremos)
              ],
              radius: 0.6, // Ajusta el radio para el efecto deseado
              center: Alignment(0.0, 0.7), // Centrado un poco hacia arriba
              stops: [0.3, 1.0], // Controla la transición entre colores
            ),
          ),
        ),
        // IconButton para cerrar sesión

        Positioned(
          top: MediaQuery.of(context).padding.top +
              10, // Ajusta posición superior
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Row(
                children: [
                  // Imagen desde los assets
                  Padding(
                    padding: const EdgeInsets.only(
                        left: 16.0), // Espaciado izquierdo
                    child: Image.asset(
                      'assets/images/splash_logo.png', // Reemplaza con la ruta correcta de tu imagen
                      width: MediaQuery.of(context).size.width *
                          0.10, // Ajusta el tamaño según lo necesario
                      height: 50.0,
                    ),
                  ),
                  const SizedBox(width: 4.0), // Espacio entre imagen y texto

                  // Texto "Jump 2Bot" con palabras en líneas separadas

                  const Text(
                    'JUMP\n2BOT', // Salto de línea entre las palabras
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.0, // Tamaño ajustado
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.bold,
                      height:
                          1.0, // Ajusta la altura entre las líneas (opcional)
                    ),
                    textAlign:
                        TextAlign.center, // Centra el texto en ambas líneas
                  ),
                ],
              ),
              Row(
                children: [
                  SizedBox(
                    width: MediaQuery.of(context).size.width * 0.305,
                  ),
                  const Text(
                    'Cerrar sesión',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.0,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(
                      width: 2.0), // Espacio entre el texto y el icono
                  IconButton(
                    icon: const Icon(Icons.logout,
                        color: Colors.white, size: 28.0),
                    onPressed: () async {
                      // Lógica para cerrar sesión
                      final prefs = PreferenciasUsuario();
                      prefs.token = "";
                      await prefs.removeUser();
                      prefs.chatIdUser = '';
                      prefs.botToken = '';
                      prefs.chatName = '';
                      prefs.isConnected = false;
                      await prefs.removeSubscriptionFromStorage();
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        '/login',
                        (route) => false,
                      );
                    },
                    tooltip: 'Cerrar sesión',
                  ),
                ],
              ),
            ],
          ),
        ),
        // Contenido principal
        Column(
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.14),
            Container(
              height: MediaQuery.of(context).size.height * 0.172,
            ),
            /*   Image.asset(
              'assets/images/Baner.png',
              height: MediaQuery.of(context).size.height * 0.172,
              width: MediaQuery.of(context).size.width * 2.0,
            ),*/
            SizedBox(height: MediaQuery.of(context).size.height * 0.03),
            if (!isEditing)
              SizedBox(height: MediaQuery.of(context).size.height * 0.33),
            Expanded(
              child: SingleChildScrollView(
                reverse: true,
                child: _chatForm(Provider.of(context)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _chatForm(LoginBloc bloc) {
    // Chequeamos el estado de la suscripción
    final subscription = _pref.subscription;
    final hasActiveSub =
        subscription != null && subscription.status == 'active';

    return SingleChildScrollView(
      child: Container(
        decoration: BoxDecoration(
          color:
              isEditing ? Color.fromARGB(0, 255, 255, 255) : Color(0xFF3088EE),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24.0),
            topRight: Radius.circular(24.0),
          ),
          border: const Border(
            top: BorderSide(color: Color(0xff56567f), width: 2.5),
            left: BorderSide(color: Color(0xff56567f), width: 2.5),
            right: BorderSide(color: Color(0xff56567f), width: 2.5),
          ),
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8)],
        ),
        padding: EdgeInsets.all(20.0),
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: isEditing ? 20.0 : 0.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // --- HEADER ROW ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RadarEffect(isConnected: isConnected, isEditing: isEditing),
                Expanded(
                  child: Text(
                    _pref.chatName.isEmpty
                        ? "Nombre del grupo"
                        : _pref.chatName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: isEditing ? 16 : 18,
                      color: isEditing ? Colors.white : Colors.black,
                    ),
                  ),
                ),
                Row(
                  children: [
                    if (isEditing) _BtnSave(bloc),
                    IconButton(
                      icon: Icon(
                        isEditing
                            ? Icons.keyboard_arrow_right
                            : Icons.keyboard_arrow_down,
                        color: Colors.white,
                        size: 28.0,
                      ),
                      onPressed: () {
                        setState(() => isEditing = !isEditing);
                      },
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 16),

            // --- SWITCH MODO AVANZADO (sólo si hay subscripción activa) ---
            if (isEditing)
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Modo avanzado',
                      style: TextStyle(color: Colors.white),
                    ),
                    Switch(
                      value: isAdvancedMode,
                      onChanged: (val) {
                        setState(() => isAdvancedMode = val);
                      },
                      activeColor: Color(0xFF1E88E5), // Azul claro

                      activeTrackColor: Color(0xFFBBDEFB), // Azul muy claro

                      inactiveThumbColor: Color(0xFFB0BEC5), // Gris claro

                      inactiveTrackColor: Color(0xFF78909C), // Gris medio
                    ),
                  ],
                ),
              ),

            if (isEditing) ...[
              const SizedBox(height: 16),

              chatFormFieldWithHelp(
                context: context,
                bloc: bloc,
                onChanged: bloc.changeChatName,
                initialValue:
                    _pref.chatName.isNotEmpty ? _pref.chatName : "My Group",
                hintText: "Nombre del Chat",
                labelText: "Nombre del Chat",
                stream: bloc.chatNameStream,
                icon: Icon(Icons.chat_bubble_outline_rounded,
                    color: Colors.white),
                helpText:
                    "Aquí puedes poner el nombre de tu grupo de Telegram. "
                    "Será visible para identificar el chat cuando envíes mensajes.",
              ),

              const SizedBox(height: 16),

              // Campo de chatId
              // Campo de Chat ID con botón de ayuda
              chatFormFieldWithHelp(
                context: context,
                bloc: bloc,
                onChanged: bloc.changeChatId,
                initialValue: _pref.chatIdUser,
                hintText: "e.g. -111111111",
                labelText: "Chat Id",
                stream: bloc.chatIdStream,
                icon: Icon(Icons.auto_awesome_mosaic, color: Colors.white),
                helpText:
                    "Recuerda copiar el chatId que proporciona el bot de Telegram luego de Añadirlo al grupo"
                    "Lo necesitas para que el bot sepa a qué chat enviar los mensajes.",
              ),

              const SizedBox(height: 16),

              if (isAdvancedMode) ...[
                StreamBuilder<String>(
                  stream: bloc.botTokenStream,
                  initialData: _pref.botToken,
                  builder: (context, snapshot) {
                    final token = snapshot.data ?? '';
                    final defaultToken =
                        '8056184979:AAE3jdgeJh3WsnSOZJ2jyMxkhxz2WtsnKqs';

                    final shouldObscure = token == defaultToken ||
                        token.startsWith('8056184979:AAE3jdge');

                    return chatFormFieldWithHelp(
                      context: context,
                      bloc: bloc,
                      onChanged: bloc.changeBotToken,
                      initialValue: token,
                      hintText:
                          "e.g. 123456:ABC-DEF1234ghIkl-zyx57W2v1u123ew11",
                      labelText: "Bot Token",
                      stream: bloc.botTokenStream,
                      obscureText: shouldObscure,
                      icon: Container(
                        padding: const EdgeInsets.all(10.0),
                        child: Image.asset(
                          'assets/images/icon_bot.png',
                          width: 4.0,
                          height: 4.0,
                          fit: BoxFit.contain,
                        ),
                      ),
                      helpText: shouldObscure
                          ? "Estás usando el bot predeterminado. Si quieres usar tu propio bot, reemplaza este valor."
                          : "Este es tu token personal. Telegram te lo dio al crear tu bot.",
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                // Aseguramos que todos los hijos se alineen en el centro vertical
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(),

                  // Fila con el botón de test y el de ayuda
                  Row(
                    // También aquí centramos verticalmente
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      btnTest(isConnected, onTest),

                      const SizedBox(width: 8),

                      // Botón de ayuda
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              backgroundColor: Colors.grey[900],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              titlePadding:
                                  EdgeInsets.only(left: 24, right: 0, top: 16),
                              contentPadding:
                                  EdgeInsets.fromLTRB(24, 8, 24, 16),
                              title: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Ayuda',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.close),
                                    color: Colors.white,
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                  ),
                                ],
                              ),
                              content: Text(
                                'Aquí puedes probar la conexión de tu bot. '
                                'Presiona “Test” para enviar un mensaje de prueba al chat configurado.',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          // Fijamos ancho/alto idénticos y alineamos su contenido al centro
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.help_outline,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 4.0),
            ],

            // Botón de conectar (o lo que ya tengas)
            _btnConect(bloc),
            const SizedBox(height: 10.0),
          ],
        ),
      ),
    );
  }

  _logOut(BuildContext context) async {
    final prefs = new PreferenciasUsuario();
    prefs.token = "";
    Navigator.pushReplacementNamed(context, 'login');
  }

  Widget _BtnSave(LoginBloc bloc) {
    return StreamBuilder(
        stream: bloc.formChatStream,
        builder: (BuildContext context, AsyncSnapshot snapshot) {
          return IconButton(
            icon: Icon(
              Icons.save_outlined,
              color: isSaving ? Colors.grey : Colors.white,
              size: 28,
            ),
            onPressed: () async {
              print("__OnPressed 1");

              final prefs = new PreferenciasUsuario();

              if (bloc.chatName.isNotEmpty &&
                  bloc.chatId.isNotEmpty &&
                  bloc.botToken.isNotEmpty) {
                print("__OnPressed 2");
                Map info = await userProvider.updateChatSettings(
                    bloc.chatId, bloc.botToken, bloc.chatName, _pref.user?.id);
                print("__OnPressed 3");
                setState(() {
                  isSaving = true;
                });
                print("__OnPressed 4");
                if (info['ok']) {
                  prefs.chatIdUser = bloc.chatId;
                  prefs.botToken = bloc.botToken;
                  prefs.chatName = bloc.chatName;
                  Fluttertoast.showToast(
                    msg: "Cambios guardados",
                    toastLength: Toast.LENGTH_LONG,
                    gravity: ToastGravity.TOP,
                    timeInSecForIosWeb: 1,
                    backgroundColor: Color(0xFF1D88E6),
                    textColor: Colors.white,
                    fontSize: 16.0,
                  );
                } else {
                  print("_______________${info}");
                  Fluttertoast.showToast(
                    msg: info['message'],
                    toastLength: Toast.LENGTH_LONG,
                    gravity: ToastGravity.TOP,
                    timeInSecForIosWeb: 1,
                    backgroundColor: Colors.red,
                    textColor: Colors.white,
                    fontSize: 16.0,
                  );
                }
                setState(() {
                  isSaving = false;
                });
              }
            },
          );
        });
  }

  // Botón con lógica de conexión
  Widget _btnConect(LoginBloc bloc) {
    return Container(
      width: isEditing ? 300.0 : 330.0,
      height: 42.0,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
            color: Colors.white, // Color del borde
            width: isEditing && isConnected ? 0 : 1 // Grosor del borde
            ),
        color: isConnected && _pref.chatIdUser.isNotEmpty
            ? Color(0xFF1D88E6)
            : Color.fromARGB(5, 255, 255, 255),
      ),
      child: TextButton(
        onPressed: isFetching
            ? null // Desactiva el botón mientras isFetching es true
            : () async {
                setState(() {
                  isFetching = true; // Activa el estado de carga
                });

                if (_pref.chatName.isEmpty) {
                  Fluttertoast.showToast(
                    msg: "Necesito configurar las opciones del chat primero",
                    toastLength: Toast.LENGTH_LONG,
                    gravity: ToastGravity.TOP,
                    timeInSecForIosWeb: 1,
                    backgroundColor: Colors.red,
                    textColor: Colors.white,
                    fontSize: 16.0,
                  );
                  setState(() {
                    isFetching = false; // Restablece el estado de carga
                  });
                  return;
                }

                if (isConnected) {
                  final service = FlutterBackgroundService();
                  _pref.isConnected = false;
                  service.invoke("stopService");
                  await flutterLocalNotificationsPlugin.cancel(888);

                  setState(() {
                    isConnected = false;
                    isFetching = false; // Restablece el estado de carga
                  });
                } else {
                  // Verificar suscripción antes de conectar
                  final tieneAcceso = await verificarSuscripcion(usuario!.id);
                  if (tieneAcceso) {
                    final service = FlutterBackgroundService();
                    _pref.isConnected = true;

                    setState(() {
                      isConnected = true;
                    });

                    await service.startService();
                  }

                  setState(() {
                    isFetching = false; // Restablece el estado de carga
                  });
                }
              },
        child: Text(
          isFetching
              ? 'Conectando...' // Texto mientras se realiza la petición
              : isConnected && _pref.chatIdUser.isNotEmpty
                  ? 'Desconectar'
                  : "Conectar",
          style: const TextStyle(
              color: Colors.white,
              fontFamily: 'Poppins',
              fontSize: 16.0,
              fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
