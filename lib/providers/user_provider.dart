import 'dart:convert';
import 'dart:io';

import 'package:dissau_automatic/src/preferencias_usuarios/preferencias_usuario.dart';
import 'package:dissau_automatic/src/utils/utils.dart';

import 'package:http/http.dart' as http;
import 'package:device_info_plus/device_info_plus.dart';

class UserProvider {
  final _prefs = new PreferenciasUsuario();

  Future<Map<String, dynamic>> registerUser(
      String email, String password) async {
    // Obtener información del dispositivo
    final deviceInfo = DeviceInfoPlugin();
    String deviceId = '';
    String deviceModel = '';

    try {
      if (Platform.isAndroid) {
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id ?? ''; // ID único del dispositivo Android
        deviceModel = androidInfo.model ?? ''; // Modelo del dispositivo Android
      } else if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        deviceId =
            iosInfo.identifierForVendor ?? ''; // ID único del dispositivo iOS
        deviceModel =
            iosInfo.utsname.machine ?? ''; // Modelo del dispositivo iOS
      }
    } catch (e) {
      print("Error al obtener la información del dispositivo: $e");
    }

    // Datos de autenticación con detalles del dispositivo
    final authData = {
      'email': email,
      'password': password,
      'name': email,
      "role": "USER_ROLE",
      'deviceId': deviceId,
      'deviceModel': deviceModel
    };

    // Petición HTTP
    final resp = await http.post(
      Uri.parse('${URl_Server}user/register'),
      body: json.encode(authData),
      headers: {
        'Content-Type': 'application/json',
      },
    );

    // Decodificar respuesta

    Map<String, dynamic> decodedResp = json.decode(resp.body);
    print(decodedResp);
    final user = decodedResp['user'];
    if (decodedResp.containsKey('token')) {
      _prefs.token = decodedResp['token'];
      print("${user}");
      await _prefs.saveUser(user);
      if (user['chatSetting'] != null) {
        final chat = user['chatSetting'] as Map<String, dynamic>;
        if (chat['chatId'] != null)
          _prefs.chatIdUser = chat['chatId'] as String;
        if (chat['botToken'] != null)
          _prefs.botToken = chat['botToken'] as String;
        if (chat['chatName'] != null)
          _prefs.chatName = chat['chatName'] as String;
        // Marcar que ya estamos “conectados” a un chat
        _prefs.isConnected = true;
      } else {
        _prefs.botToken = "8056184979:AAE3jdgeJh3WsnSOZJ2jyMxkhxz2WtsnKqs";
        _prefs.chatName = "My Group";
      }
      return {'ok': true, 'token': decodedResp['token'], 'user': user};
    } else {
      final errorMessage =
          decodedResp['message'] ?? 'An unknown error occurred';
      return {'ok': false, 'message': errorMessage};
    }
  }

  Future<Map<String, dynamic>> loginUser(String email, String password) async {
    final authData = {
      'email': email,
      'password': password,
    };
    await _prefs.ensureInitialized();
    final resp = await http.post(
      Uri.parse('${URl_Server}user/login'), // Convertir a Uri
      body: json.encode(authData),
      headers: {
        'Content-Type':
            'application/json', // Asegúrate de establecer el tipo de contenido
      },
    );

    Map<String, dynamic> decodedResp = json.decode(resp.body);
    print(decodedResp);
    final user = decodedResp['user'];
    if (decodedResp.containsKey('token')) {
      _prefs.token = decodedResp['token'];
      print("${user}");
      await _prefs.saveUser(user);

      if (user['subscription'] != null) {
        _prefs.saveSubscription(user['subscription']);
      }

      if (user['chatSetting'] != null) {
        final chat = user['chatSetting'] as Map<String, dynamic>;
        if (chat['chatId'] != null)
          _prefs.chatIdUser = chat['chatId'] as String;
        if (chat['botToken'] != null)
          _prefs.botToken = chat['botToken'] as String;
        if (chat['chatName'] != null)
          _prefs.chatName = chat['chatName'] as String;
        // Marcar que ya estamos “conectados” a un chat
        _prefs.isConnected = true;
      } else {
        _prefs.botToken = "8056184979:AAE3jdgeJh3WsnSOZJ2jyMxkhxz2WtsnKqs";
        _prefs.chatName = "My Group";
      }
      return {'ok': true, 'token': decodedResp['token'], 'user': user};
    } else {
      final errorMessage =
          decodedResp['message'] ?? 'An unknown error occurred';
      return {'ok': false, 'message': errorMessage};
    }
  }

  Future<Map<String, dynamic>> changePassword(String password, userId) async {
    final authData = {
      'password': password,
    };

    final resp = await http.put(
      Uri.parse(
          '${URl_Server}user/change-passwors/${userId}'), // Convertir a Uri
      body: json.encode(authData),
      headers: {
        'Content-Type':
            'application/json', // Asegúrate de establecer el tipo de contenido
      },
    );

    Map<String, dynamic> decodedResp = json.decode(resp.body);
    print(decodedResp);

    if (resp.statusCode == 200) {
      return {'ok': true, 'message': decodedResp['message']};
    } else {
      final errorMessage =
          decodedResp['message'] ?? 'An unknown error occurred';
      return {'ok': false, 'message': errorMessage};
    }
  }

  Future<Map<String, dynamic>> updateChatSettings(
      String chatId, String botToken, String chatName, userId) async {
    final bodyData = {
      'chatId': chatId,
      'chatName': chatName,
      'botToken': botToken
    };

    final resp = await http.patch(
      Uri.parse('${URl_Server}user/chat-setting/$userId'), // Convertir a Uri
      body: json.encode(bodyData),
      headers: {
        'Content-Type':
            'application/json', // Asegúrate de establecer el tipo de contenido
      },
    );

    Map<String, dynamic> decodedResp = json.decode(resp.body);

    if (resp.statusCode == 200) {
      return {'ok': true, 'message': "Datos actualizados correctamente"};
    } else {
      final errorMessage =
          decodedResp['message'] ?? 'An unknown error occurred';
      return {'ok': false, 'message': errorMessage};
    }
  }

  Future<Map<String, dynamic>> cancelUserSubscription(int userId) async {
    final url = '${URl_Server}subscription/cancel';

    try {
      final response = await http.put(
        Uri.parse(url),
        body: json.encode({'userId': userId}),
        headers: {'Content-Type': 'application/json'},
      );

      final decodedResp = json.decode(response.body);
      print("_____ response desde el provider : $decodedResp['']");

      if (response.statusCode == 200) {
        return {
          'ok': true,
          'message': decodedResp['message'],
          'subscription': decodedResp['subscription']
        };
      } else {
        return {
          'ok': false,
          'message': decodedResp['error'] ?? 'An error occurred'
        };
      }
    } catch (e) {
      return {
        'ok': false,
        'message': 'Failed to connect to the server. Please try again.'
      };
    }
  }
}

// https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=[API_KEY]

//https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=[API_KEY]