import 'dart:convert';
import 'dart:math';
import 'package:discount_finder/screens/login_screen.dart';
import 'package:discount_finder/screens/product_results_screen.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/firestore_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CustomerScreen extends StatefulWidget {
  @override
  _CustomerScreenState createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  final radiusController = TextEditingController();
  final productTypeController = TextEditingController();
  final locationController = TextEditingController();

  bool onlyValid = false;
  String sortBy = 'distance';

  final firestore = FirestoreService();
  List<Map<String, dynamic>> filteredDiscounts = [];
  List<Map<String, dynamic>> shops = [];

  double? selectedLat;
  double? selectedLon;

  List<Map<String, dynamic>> predictions = [];

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371;
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) * cos(lat2 * pi / 180) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  Future<void> fetchPhotonSuggestions(String query) async {
    final uri = Uri.parse('https://photon.komoot.io/api/?q=$query&limit=5');
    final response = await http.get(uri);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final features = data['features'] as List<dynamic>;
      setState(() {
        predictions = features.map((f) {
          final props = f['properties'];
          final coords = f['geometry']['coordinates'];
          return {
            'label': props['name'] ?? props['label'] ?? 'Unknown',
            'lat': coords[1],
            'lon': coords[0],
          };
        }).toList();
      });
    } else {
      setState(() => predictions = []);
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
        MaterialPageRoute(builder: (_) => LoginScreen()), // ✅ Your login screen
        (route) => false,
      );
    }
  }

  void search() async {
    if (selectedLat == null || selectedLon == null || radiusController.text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Please enter location and radius")));
      return;
    }

    final lat = selectedLat!;
    final lon = selectedLon!;
    final radius = double.parse(radiusController.text);

    shops = await firestore.getAllShops();
    final discounts = await firestore.getDiscounts();

    final filtered = discounts.where((d) {
      final shop = shops.firstWhere((s) => s['id'] == d['shopId']);
      final distance = _calculateDistance(lat, lon, shop['latitude'], shop['longitude']);
      final valid = !onlyValid || DateTime.parse(d['validUntil']).isAfter(DateTime.now());
      final matchesType = productTypeController.text.isEmpty ||
          d['productType'] == productTypeController.text;
      return distance <= radius && valid && matchesType;
    }).toList();

    if (sortBy == 'validity') {
      filtered.sort((a, b) =>
          DateTime.parse(a['validUntil']).compareTo(DateTime.parse(b['validUntil'])));
    } else {
      filtered.sort((a, b) {
        final shopA = shops.firstWhere((s) => s['id'] == a['shopId']);
        final shopB = shops.firstWhere((s) => s['id'] == b['shopId']);
        final distA = _calculateDistance(lat, lon, shopA['latitude'], shopA['longitude']);
        final distB = _calculateDistance(lat, lon, shopB['latitude'], shopB['longitude']);
        return distA.compareTo(distB);
      });
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductResultsScreen(
          selectedLat: lat,
          selectedLon: lon,
          radius: radius,
          productType: productTypeController.text,
          onlyValid: onlyValid,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
  title: Text('Find Discounts'),
  leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: _confirmLogout, // 👈 show logout confirmation
        ),
      actions: [
        IconButton(
        icon: Icon(Icons.logout),
        onPressed: _confirmLogout,
        ),
      ],
),

      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: locationController,
              decoration: InputDecoration(labelText: "Enter your location"),
              onChanged: (value) {
                if (value.length >= 3) fetchPhotonSuggestions(value);
                else setState(() => predictions = []);
              },
            ),
            ListView.builder(
              shrinkWrap: true,
              itemCount: predictions.length,
              itemBuilder: (context, index) {
                final prediction = predictions[index];
                return ListTile(
                  title: Text(prediction['label']),
                  onTap: () {
                    setState(() {
                      selectedLat = prediction['lat'];
                      selectedLon = prediction['lon'];
                      locationController.text = prediction['label'];
                      predictions = [];
                    });
                  },
                );
              },
            ),
            SizedBox(height: 10),
            TextField(
              controller: radiusController,
              decoration: InputDecoration(labelText: 'Radius (km)'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: productTypeController,
              decoration: InputDecoration(labelText: 'Product Type'),
            ),
            Row(
              children: [
                Checkbox(
                  value: onlyValid,
                  onChanged: (v) => setState(() => onlyValid = v!),
                ),
                Text('Only valid discounts'),
              ],
            ),
            ElevatedButton(child: Text('Search'), onPressed: search),
            SizedBox(height: 20),
            ...filteredDiscounts.map((d) {
              final shop = shops.firstWhere((s) => s['id'] == d['shopId']);
              return ListTile(
                title: Text(d['title']),
                subtitle: Text('${d['description']}\nValid Until: ${d['validUntil']}'),
                trailing: Text(shop['name']),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}