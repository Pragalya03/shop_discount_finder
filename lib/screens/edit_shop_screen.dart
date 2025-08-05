import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EditShopScreen extends StatefulWidget {
  final String shopId;
  final Map<String, dynamic> shopData;

  EditShopScreen({required this.shopId, required this.shopData});

  @override
  _EditShopScreenState createState() => _EditShopScreenState();
}

class _EditShopScreenState extends State<EditShopScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nameController;
  late TextEditingController ownerController;
  late TextEditingController latController;
  late TextEditingController longController;
  late TextEditingController imageUrlController;
  bool isActive = false;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.shopData['name']);
    ownerController = TextEditingController(text: widget.shopData['ownerName']);
    latController = TextEditingController(text: widget.shopData['latitude'].toString());
    longController = TextEditingController(text: widget.shopData['longitude'].toString());
    imageUrlController = TextEditingController(text: widget.shopData['imageUrl'] ?? '');
    isActive = (widget.shopData['status'] ?? 'inactive').toLowerCase() == 'active';
  }

  Future<void> _saveChanges() async {
    if (_formKey.currentState!.validate()) {
      try {
        await FirebaseFirestore.instance
            .collection('shops')
            .doc(widget.shopId)
            .update({
          'name': nameController.text.trim(),
          'ownerName': ownerController.text.trim(),
          'latitude': double.tryParse(latController.text.trim()) ?? 0.0,
          'longitude': double.tryParse(longController.text.trim()) ?? 0.0,
          'imageUrl': imageUrlController.text.trim(),
          'status': isActive ? 'active' : 'inactive',
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Shop details updated successfully!')),
        );

        Navigator.pop(context, true); // Return true to trigger refresh
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update shop details')),
        );
      }
    }
  }

  Future<void> _confirmAndDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Shop'),
        content: Text(
          'Are you sure you want to delete this shop and all its discounts? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            child: Text('Cancel'),
            onPressed: () => Navigator.pop(context, false),
          ),
          ElevatedButton(
            child: Text('Delete'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final shopId = widget.shopId;
        final user = FirebaseAuth.instance.currentUser;

        // Delete all discounts first
        final discountQuery = await FirebaseFirestore.instance
            .collection('discounts')
            .where('shopId', isEqualTo: shopId)
            .get();

        for (var doc in discountQuery.docs) {
          await doc.reference.delete();
        }

        // Delete shop
        await FirebaseFirestore.instance.collection('shops').doc(shopId).delete();

        // Decrement numberOfShops
        final ownerRef = FirebaseFirestore.instance
            .collection('shopOwners')
            .doc(user!.email);

        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final snapshot = await transaction.get(ownerRef);
          if (snapshot.exists) {
            final currentCount = snapshot.data()?['numberOfShops'] ?? 0;
            final newCount = currentCount > 0 ? currentCount - 1 : 0;
            transaction.update(ownerRef, {'numberOfShops': newCount});
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Shop and related discounts deleted.')),
        );
        Navigator.pop(context, true);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete shop: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Edit Shop")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: nameController,
                decoration: InputDecoration(labelText: "Shop Name"),
                validator: (value) => value!.isEmpty ? 'Enter shop name' : null,
              ),
              TextFormField(
                controller: ownerController,
                decoration: InputDecoration(labelText: "Owner Name"),
                validator: (value) => value!.isEmpty ? 'Enter owner name' : null,
              ),
              TextFormField(
                controller: latController,
                decoration: InputDecoration(labelText: "Latitude"),
                keyboardType: TextInputType.number,
                validator: (value) => value!.isEmpty ? 'Enter latitude' : null,
              ),
              TextFormField(
                controller: longController,
                decoration: InputDecoration(labelText: "Longitude"),
                keyboardType: TextInputType.number,
                validator: (value) => value!.isEmpty ? 'Enter longitude' : null,
              ),
              TextFormField(
                controller: imageUrlController,
                decoration: InputDecoration(labelText: "Image URL"),
              ),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Status: ${isActive ? 'Active' : 'Inactive'}"),
                  Switch(
                    value: isActive,
                    onChanged: (value) {
                      setState(() {
                        isActive = value;
                      });
                    },
                  ),
                ],
              ),
              SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _saveChanges,
                icon: Icon(Icons.save),
                label: Text("Save Changes"),
              ),
              SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _confirmAndDelete,
                icon: Icon(Icons.delete_forever, color: Colors.red),
                label: Text("Delete Shop", style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
