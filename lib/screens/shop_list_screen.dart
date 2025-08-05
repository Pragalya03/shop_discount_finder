import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart'; // ✅ Added

import 'shop_owner_home_screen.dart';
import 'shop_owner_screen.dart';
import 'edit_shop_screen.dart';
import 'login_screen.dart';

class ShopListScreen extends StatefulWidget {
  const ShopListScreen({Key? key}) : super(key: key);

  @override
  _ShopListScreenState createState() => _ShopListScreenState();
}

class _ShopListScreenState extends State<ShopListScreen> {
  List<Map<String, dynamic>> shops = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchShops();
  }

  Future<void> fetchShops() async {
  final user = FirebaseAuth.instance.currentUser;

  // ✅ Step 3: Check if user is logged in
  if (user == null) {
    print('User is not logged in');
    setState(() => isLoading = false);
    return;
  }

  print('Logged in user email: ${user.email}'); // ✅ Step 2

  try {
    final querySnapshot = await FirebaseFirestore.instance
        .collection('shops')
        .where('ownerEmail', isEqualTo: user.email)
        .get();

    print('Documents fetched: ${querySnapshot.docs.length}'); // ✅ Step 2
    for (var doc in querySnapshot.docs) {
      print(doc.data()); // ✅ Step 2: Print shop data
    }

    final shopList = querySnapshot.docs.map((doc) {
      final data = doc.data();
      data['shopId'] = doc.id;
      return data;
    }).toList();

    setState(() {
      shops = shopList;
      isLoading = false;
    });
  } catch (e) {
    print("Error fetching shops: $e");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Failed to load shops")),
    );
    setState(() => isLoading = false);
  }
}

  Future<void> _editShop(String shopId, Map<String, dynamic> shopData) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditShopScreen(shopId: shopId, shopData: shopData),
      ),
    );

    if (result == true) {
      fetchShops();
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Logout Confirmation"),
        content: Text("You will be logged out. Continue?"),
        actions: [
          TextButton(
            child: Text("Cancel"),
            onPressed: () => Navigator.pop(context, false),
          ),
          ElevatedButton(
            child: Text("Logout"),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await FirebaseAuth.instance.signOut();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<bool> _onWillPop() async {
    await _confirmLogout();
    return false;
  }

  Widget _buildStatusChip(String status) {
    final isActive = status.toLowerCase() == 'Active';
    return Chip(
      label: Text(status, style: TextStyle(color: Colors.white)),
      backgroundColor: isActive ? Colors.green : Colors.red,
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Your Shops'),
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: _confirmLogout,
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.logout),
              onPressed: _confirmLogout,
            ),
          ],
        ),
        body: isLoading
            ? Center(child: CircularProgressIndicator())
            : shops.isEmpty
                ? Center(child: Text('No shops found.'))
                : ListView.builder(
                    itemCount: shops.length,
                    itemBuilder: (context, index) {
                      final shop = shops[index];
                      final imageUrl = shop['imageUrl'];

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // ✅ CachedNetworkImage used here
                              imageUrl != null && imageUrl.toString().isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                                      child: CachedNetworkImage(
                                        imageUrl: imageUrl,
                                        height: 180,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        placeholder: (context, url) => Container(
                                          height: 180,
                                          child: Center(child: CircularProgressIndicator()),
                                        ),
                                        errorWidget: (context, url, error) => Container(
                                          height: 180,
                                          color: Colors.grey[300],
                                          child: Center(child: Text("Image not available")),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      height: 180,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[300],
                                        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                                      ),
                                      child: Center(child: Text('No Image')),
                                    ),
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      shop['name'] ?? 'Unnamed Shop',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade900,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Owner: ${shop['ownerName'] ?? 'Unknown'}',
                                      style: TextStyle(color: Colors.grey[700]),
                                    ),
                                    SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(Icons.location_on, color: Colors.red, size: 18),
                                        SizedBox(width: 4),
                                        Text(
                                          '(${shop['latitude']?.toStringAsFixed(4)}, ${shop['longitude']?.toStringAsFixed(4)})',
                                          style: TextStyle(color: Colors.grey[700]),
                                        ),
                                        Spacer(),
                                        _buildStatusChip(shop['status'] ?? 'Unknown'),
                                      ],
                                    ),
                                    SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        TextButton.icon(
                                          onPressed: () => _editShop(shop['shopId'], shop),
                                          icon: Icon(Icons.edit, color: Colors.blue),
                                          label: Text('Edit'),
                                        ),
                                        TextButton.icon(
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => ShopOwnerHomeScreen(shopId: shop['shopId']),
                                              ),
                                            );
                                          },
                                          icon: Icon(Icons.arrow_forward_ios, color: Colors.green),
                                          label: Text('View'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ShopOwnerScreen()),
            );
          },
          label: Text('Register Shop'),
          icon: Icon(Icons.add_business),
        ),
      ),
    );
  }
}
