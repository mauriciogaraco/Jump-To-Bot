import 'package:dissau_automatic/src/preferencias_usuarios/preferencias_usuario.dart';
import 'package:dissau_automatic/src/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PaymentPage extends StatefulWidget {
  final Map<String, dynamic> arguments;

  const PaymentPage({Key? key, required this.arguments}) : super(key: key);

  @override
  _PaymentPageState createState() => _PaymentPageState();
}

final subscription = PreferenciasUsuario().subscription;
final _pref = new PreferenciasUsuario();
final usuario = PreferenciasUsuario().user;

// Método para crear la suscripción
/// Función que une la creación de la suscripción y el proceso de pago
class _PaymentPageState extends State<PaymentPage> {
  bool isLoading = false;

  // Método para crear la suscripción
  /// Función que une la creación de la suscripción y el proceso de pago
  Future<void> processPayment() async {
    setState(() {
      isLoading = true;
    });
    try {
      // 1. Crear suscripción en el servidor
      final url = Uri.parse('${URl_Server}subscription/create');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(
            {'userId': usuario!.id, 'priceId': widget.arguments['price_id']}),
      );
      if (response.statusCode != 200) {
        throw Exception('Error: ${response.body}');
      }
      final data = json.decode(response.body);
      if (data['createdSub'] == null) {
        throw Exception('Error: La suscripción no fue creada correctamente.');
      }
      // Guardar la suscripción en almacenamiento local
      await _pref.saveSubscription(data['createdSub']);

      final clientSecret = data['clientSecret'];
      if (clientSecret == null || clientSecret.isEmpty) {
        throw Exception('Error: Client Secret no está disponible.');
      }

      // 2. Inicializar el PaymentSheet con los parámetros deseados
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Dissau Jumb2Bot',
          allowsDelayedPaymentMethods: false,
          style: ThemeMode.dark,
          appearance: const PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              background: Color(0xFF31314B),
              primary: Color(0xFF1D88E6),
              componentBackground: Color(0xFF212D63),
              icon: Colors.white,
              primaryText: Colors.white,
              secondaryText: Color(0xFFABB2BF),
              placeholderText: Color(0xFFABB2BF),
              componentText: Colors.white,
              componentDivider: Color(0xFF1D88E6),
              componentBorder: Color(0xFF1D88E6),
            ),
            shapes: PaymentSheetShape(
              borderRadius: 8.0,
            ),
            primaryButton: PaymentSheetPrimaryButtonAppearance(
              colors: PaymentSheetPrimaryButtonTheme(
                dark: PaymentSheetPrimaryButtonThemeColors(
                  background: Color(0xFF1D88E6),
                  text: Color(0xFF1A1B25),
                ),
              ),
              shapes: PaymentSheetPrimaryButtonShape(
                borderWidth: 2,
              ),
            ),
          ),
        ),
      );

      // 3. Presentar el PaymentSheet y esperar la interacción del usuario
      await Stripe.instance.presentPaymentSheet();

      // 4. Actualizar el estado de la suscripción si es necesario
      // (Aquí se asume que ya se tiene la suscripción en almacenamiento local)
      if (subscription?.status != 'active') {
        final updatedSubscription = subscription!.copyWith(status: 'active');
        await _pref.updateSubscriptionInStorage(updatedSubscription);
      }

      // 5. Mostrar mensaje de éxito y redirigir al usuario
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pago confirmado con éxito')),
      );
      Navigator.pushNamed(context, '/profile/home');
    } catch (e) {
      // Si es un error de Stripe se muestra el mensaje específico
      if (e is StripeException) {
        print('Error Stripe: ${e.error.localizedMessage}');
        Fluttertoast.showToast(
          msg: 'Error: ${e.error.localizedMessage}',
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: Colors.red,
          textColor: Colors.white,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.error.localizedMessage}')),
        );
      } else {
        // Mostrar el error devuelto del backend o el error general
        print('Error en el proceso de pago: $e');
        Fluttertoast.showToast(
          msg: 'Error en el proceso de pago: $e',
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: Colors.red,
          textColor: Colors.white,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al procesar el pago')),
        );
      }
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final arguments = widget.arguments;
    final productName = arguments['product_name'] ?? 'Plan';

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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.chevron_left_sharp,
                        size: 30, color: Colors.white),
                    padding: const EdgeInsets.only(top: 20.0),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                    child: Icon(
                  Icons.payment_rounded,
                  color: Colors.white,
                  size: 90,
                )),
                const SizedBox(height: 40),
                Text(
                  productName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 60),
                const Spacer(),
                _buildButton(
                  label: isLoading ? 'Procesando pago...' : 'Pagar ahora',
                  onPressed: isLoading ? null : processPayment,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButton(
      {required String label, required VoidCallback? onPressed}) {
    return Container(
      width: 320.0,
      height: 52.0,
      decoration: BoxDecoration(
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF372781),
            blurRadius: 20.0,
            offset: Offset(0.0, 8.0),
          )
        ],
        borderRadius: BorderRadius.circular(50.0),
        color: Color(0xFF1D88E6),
      ),
      child: TextButton(
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'Poppins',
            fontSize: 18.0,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
