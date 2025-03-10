import 'package:flutter/material.dart';

class UpdateRequiredPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: _placeholder());
  }

  Widget _placeholder() {
    return Stack(
      children: [
        // Imagen de fondo con degradado
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              colors: [
                Color(0xFF372781), // Color principal (centro)
                Color(0xFF25253A), // Color de fondo (extremos)
              ],
              radius: 0.6, // Ajusta el radio para el efecto deseado
              center: Alignment
                  .topRight, // Centrado hacia la esquina superior derecha
              stops: [0.3, 1.0], // Controla la transición entre colores
            ),
          ),
        ),
        SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.system_update, color: Colors.white, size: 100),
                  SizedBox(height: 20),
                  const Text(
                    'Es necesario actualizar la aplicación',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      // Redirigir a la descarga
                    },
                    child: Text('Actualizar Ahora'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
