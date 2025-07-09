import 'package:dissau_automatic/providers/chat_settings.dart';

class UserModel {
  final int id;
  final String email;
  final String name;
  final String referralCode;
  final String? referredBy;
  final String stripeCustomerId;
  final String createdAt;
  final String updatedAt;
  final String role;
  final String deviceId;
  final String devieModel;
  final ChatSetting? chatSetting; // <-- nuevo campo

  UserModel(
      {required this.id,
      required this.email,
      required this.name,
      required this.referralCode,
      required this.referredBy,
      required this.stripeCustomerId,
      required this.createdAt,
      required this.updatedAt,
      required this.role,
      required this.deviceId,
      required this.devieModel,
      required this.chatSetting});

  // Convertir de JSON a objeto
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      email: json['email'],
      name: json['name'],
      referralCode: json['referralCode'],
      referredBy: json['referredBy'],
      stripeCustomerId: json['stripeCustomerId'],
      createdAt: json['createdAt'],
      updatedAt: json['updatedAt'],
      role: json['role'],
      deviceId: json['deviceId'],
      devieModel: json['devieModel'],
      chatSetting: json['chatSetting'] != null
          ? ChatSetting.fromJson(json['chatSetting'] as Map<String, dynamic>)
          : null,
    );
  }

  // Convertir de objeto a JSON
  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'email': email,
      'name': name,
      'referralCode': referralCode,
      'referredBy': referredBy,
      'stripeCustomerId': stripeCustomerId,
      'deviceId': deviceId,
      'deviceModel': devieModel,
      'role': role,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };

    if (chatSetting != null) {
      data['chatSetting'] = chatSetting!.toJson();
    }

    return data;
  }
}
