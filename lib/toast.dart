import 'package:material_ui/material_ui.dart';
import 'package:fluttertoast/fluttertoast.dart';

void showToast(String toastText) {
  Fluttertoast.showToast(
      msg: toastText,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.SNACKBAR,
      timeInSecForIosWeb: 1,
      backgroundColor: Colors.black54,
      textColor: Colors.white
  );
}