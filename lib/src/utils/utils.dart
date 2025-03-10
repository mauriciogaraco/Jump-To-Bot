import 'package:flutter/material.dart';

String URl_Server = "https://app.jump2bot.com/";
//String URl_Server = "https://jumb2bot-backend.onrender.com/";

/*String Stripe_Public_key =
    "pk_test_51P4caFDrtegwEnl3baIqBDl1Id2beUGIBBUQOK2UfhThO0buETVWO3RDt5WZgc00Vk4qQa7HgFIENycYkCWuw4Jq00sw8wPXAX";*/

String Stripe_Public_key =
    'pk_live_51P4caFDrtegwEnl3LU0tKogwSkYGPGL6akCZ7DF1gwjl1LiFWuKYbrXzRrVz7NVR3KlhKTNzneyksm5uWNMnXepY00MkoKsDBb';

void showAlert(BuildContext context, String message) {
  showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Error"),
          content: Text(message),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(), child: Text("Ok"))
          ],
        );
      });
}
