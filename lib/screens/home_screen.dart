
import 'package:flutter/material.dart';
import 'customer_screen.dart';
import 'shop_owner_screen.dart';

class HomeScreen extends StatelessWidget {
  final String userType;

  HomeScreen({required this.userType});

  @override
  Widget build(BuildContext context) {
    return userType == 'shop_owner'
        ? ShopOwnerScreen()
        : CustomerScreen();
  }
}
