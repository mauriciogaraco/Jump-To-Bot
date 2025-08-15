import 'package:dissau_automatic/src/bloc/login_bloc.dart';
import 'package:dissau_automatic/src/widgets/form_fields.dart';
import 'package:flutter/material.dart';

/// Un Row que contiene tu campo y, al final, un botón circular con “?”
/// Al pulsarlo muestra un AlertDialog con [helpText].
Widget chatFormFieldWithHelp({
  required BuildContext context,
  required LoginBloc bloc,
  required void Function(String) onChanged,
  required String initialValue,
  required String hintText,
  required String labelText,
  required Stream<String> stream,
  required Widget icon,
  required String helpText,
  bool obscureText = false, // <-- AÑADIDO
}) {
  return Row(
    children: [
      // El campo de texto (expande para usar el espacio restante)
      Expanded(
        child: chatFormField(
          bloc,
          onChanged,
          initialValue,
          hintText,
          labelText,
          stream,
          icon,
          obscureText: obscureText, // <-- PASADO AQUÍ
        ),
      ),

      const SizedBox(width: 8),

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
              titlePadding: EdgeInsets.only(left: 24, right: 0, top: 16),
              contentPadding: EdgeInsets.fromLTRB(24, 8, 24, 16),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Info',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close),
                    color: Colors.white,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              content: Text(
                helpText,
                style: TextStyle(color: Colors.white70),
              ),
            ),
          );
        },
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white24,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.help_outline,
            size: 20,
            color: Colors.white,
          ),
        ),
      ),
    ],
  );
}
