import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import 'shop_list_screen.dart';
import '../services/firestore_service.dart';

class ShopOwnerScreen extends StatefulWidget {
  @override
  _ShopOwnerScreenState createState() => _ShopOwnerScreenState();
}

class _ShopOwnerScreenState extends State<ShopOwnerScreen> {
  final nameController = TextEditingController();
  final latController = TextEditingController();
  final lonController = TextEditingController();
  final ownerNameController = TextEditingController();
  final imageUrlController = TextEditingController();
  final firestore = FirestoreService();

  String status = 'Active';
  bool isRegistering = false;

  void registerShop() async {
    setState(() {
      isRegistering = true;
    });

    try {
      print("🔄 Registering shop...");
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('User not logged in')),
        );
        return;
      }

      final shopId = Uuid().v4();
      final name = nameController.text.trim();
      final latText = latController.text.trim();
      final lonText = lonController.text.trim();
      final ownerName = ownerNameController.text.trim();
      final imageUrl = imageUrlController.text.trim();

      if (name.isEmpty || latText.isEmpty || lonText.isEmpty || ownerName.isEmpty || imageUrl.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('All fields and image URL are required')),
        );
        return;
      }

      double lat, lon;
      try {
        lat = double.parse(latText);
        lon = double.parse(lonText);
      } catch (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invalid latitude or longitude')),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Registering shop, please wait...')),
      );

      await firestore.addShop(
        shopId: shopId,
        name: name,
        latitude: lat,
        longitude: lon,
        ownerEmail: user.email ?? 'unknown',
        ownerName: ownerName,
        status: status,
        imageUrl: imageUrl,
      );
      
      print("✅ Shop added to Firestore");

      final ownerRef = FirebaseFirestore.instance.collection('shopOwners').doc(user.uid);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(ownerRef);
        if (snapshot.exists) {
          final currentCount = snapshot.data()?['numberOfShops'] ?? 0;
          transaction.update(ownerRef, {'numberOfShops': currentCount + 1});
          print("📈 Updated shop count");
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Shop Registered Successfully')),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ShopListScreen()),
      );
    } catch (e) {
      print('❌ Error occurred during shop registration: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to register shop')),
      );
    } finally {
      setState(() {
        isRegistering = false;
      });
      print("🔚 Registration process complete");
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    latController.dispose();
    lonController.dispose();
    ownerNameController.dispose();
    imageUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Register Shop')),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: ownerNameController,
                  decoration: InputDecoration(labelText: 'Your Name'),
                ),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(labelText: 'Shop Name'),
                ),
                TextField(
                  controller: latController,
                  decoration: InputDecoration(labelText: 'Latitude'),
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                ),
                TextField(
                  controller: lonController,
                  decoration: InputDecoration(labelText: 'Longitude'),
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                ),
                DropdownButtonFormField<String>(
                  value: status,
                  items: ['Active', 'Closed'].map((e) {
                    return DropdownMenuItem(value: e, child: Text(e));
                  }).toList(),
                  onChanged: (value) => setState(() => status = value!),
                  decoration: InputDecoration(labelText: 'Status'),
                ),
                TextField(
                  controller: imageUrlController,
                  decoration: InputDecoration(labelText: 'Image URL'),
                  onChanged: (_) => setState(() {}), // To refresh image preview
                ),
                SizedBox(height: 10),
                imageUrlController.text.isNotEmpty
                    ? Image.network(
                        imageUrlController.text,
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Text("Invalid image URL", style: TextStyle(color: Colors.red)),
                      )
                    : Text("Image preview will appear here", style: TextStyle(color: Colors.grey)),
                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: isRegistering ? null : registerShop,
                  child: isRegistering
                      ? CircularProgressIndicator(color: Colors.white)
                      : Text('Register Shop'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
