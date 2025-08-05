import 'dart:math';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';

class ProductResultsScreen extends StatefulWidget {
  final double selectedLat;
  final double selectedLon;
  final double radius;
  final String productType;
  final bool onlyValid;

  ProductResultsScreen({
    required this.selectedLat,
    required this.selectedLon,
    required this.radius,
    required this.productType,
    required this.onlyValid,
  });

  @override
  _ProductResultsScreenState createState() => _ProductResultsScreenState();
}

class _ProductResultsScreenState extends State<ProductResultsScreen> {
  final firestore = FirestoreService();
  String sortBy = 'distance';
  bool ascending = true;
  TextEditingController _searchController = TextEditingController();
  String searchQuery = '';

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371; // Earth's radius in km
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) * cos(lat2 * pi / 180) *
            sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  Future<List<Map<String, dynamic>>> _getFilteredResults() async {
    final shops = await firestore.getAllShops();
    final discounts = await firestore.getDiscounts();

    var filtered = discounts.where((d) {
      final shop = shops.firstWhere((s) => s['id'] == d['shopId'], orElse: () => {});
      if (shop.isEmpty) return false;

      final lat = shop['latitude'];
      final lon = shop['longitude'];
      if (lat == null || lon == null) return false;

      final distance = _calculateDistance(widget.selectedLat, widget.selectedLon, lat, lon);
      final validUntilStr = d['validUntil'];
      bool valid = true;

      if (widget.onlyValid && validUntilStr != null) {
        try {
          final validUntil = DateTime.parse(validUntilStr);
          valid = validUntil.isAfter(DateTime.now());
        } catch (_) {
          valid = false;
        }
      }

      final matchesType = widget.productType.isEmpty || d['productType'] == widget.productType;
      final matchesSearch = searchQuery.isEmpty || (d['description']?.toLowerCase().contains(searchQuery.toLowerCase()) ?? false);

      d['distance'] = distance;
      d['shopName'] = shop['name'] ?? 'Unknown';

      return distance <= widget.radius && valid && matchesType && matchesSearch;
    }).toList();

    Comparator<Map<String, dynamic>> comparator;

    if (sortBy == 'validity') {
      comparator = (a, b) {
        final aDate = DateTime.tryParse(a['validUntil'] ?? '') ?? DateTime.now();
        final bDate = DateTime.tryParse(b['validUntil'] ?? '') ?? DateTime.now();
        return aDate.compareTo(bDate);
      };
    } else if (sortBy == 'savings') {
      double savings(Map<String, dynamic> d) {
        final original = double.tryParse(d['originalPrice']?.toString() ?? '0') ?? 0;
        final value = double.tryParse(d['discountValue']?.toString() ?? '0') ?? 0;
        return d['discountType'] == 'percentage off' ? original * value / 100 : 0;
      }

      comparator = (a, b) => savings(b).compareTo(savings(a));
    } else {
      comparator = (a, b) => (a['distance'] as double).compareTo(b['distance'] as double);
    }

    filtered.sort(comparator);
    if (!ascending) filtered = filtered.reversed.toList();

    return filtered;
  }

  Color _getBadgeColor(String type) {
    switch (type.toLowerCase()) {
      case 'percentage off':
        return Colors.green;
      case 'buy one get one':
        return Colors.orange;
      case 'cashback':
        return Colors.blue;
      case 'flat rate':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Filtered Discounts")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        searchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search by description',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                    ),
                  ),
                ),
                SizedBox(width: 12),
                DropdownButton<String>(
                  value: sortBy,
                  icon: Icon(Icons.sort),
                  underline: Container(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        sortBy = value;
                      });
                    }
                  },
                  items: [
                    DropdownMenuItem(value: 'distance', child: Text('Distance')),
                    DropdownMenuItem(value: 'validity', child: Text('Validity')),
                    DropdownMenuItem(value: 'savings', child: Text('Savings')),
                  ],
                ),
                SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      ascending = !ascending;
                    });
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: ascending ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      ascending ? "Asc" : "Desc",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _getFilteredResults(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                final results = snapshot.data ?? [];

                if (results.isEmpty) {
                  return Center(child: Text("No results found."));
                }

                return ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final discount = results[index];
                    final productType = discount['productType']?.toString() ?? 'Unknown';
                    final discountType = discount['discountType']?.toString().toLowerCase() ?? '';
                    final discountValue = double.tryParse(discount['discountValue']?.toString() ?? '0') ?? 0;
                    final originalPrice = double.tryParse(discount['originalPrice']?.toString() ?? '0') ?? 0;
                    final shopName = discount['shopName'] ?? 'Unknown';
                    final validUntil = discount['validUntil']?.toString() ?? 'Unknown';
                    final distance = (discount['distance'] as double).toStringAsFixed(2);
                    final description = discount['description']?.toString() ?? '';

                    String discountDetails = '';
                    if (discountType == 'percentage off') {
                      final discountedPrice = originalPrice - (originalPrice * discountValue / 100);
                      discountDetails =
                          '${discountValue.toStringAsFixed(0)}% off — Now ₹${discountedPrice.toStringAsFixed(2)} (Original ₹${originalPrice.toStringAsFixed(2)})';
                    } else if (discountType == 'buy one get one') {
                      final freeCount = (discountValue >= 1) ? discountValue.toInt() : 1;
                      discountDetails = 'Buy 1 Get $freeCount Free';
                    } else if (discountType == 'cashback') {
                      discountDetails = 'Cashback: ₹${discountValue.toStringAsFixed(2)}';
                    } else if (discountType == 'flat rate') {
                      discountDetails =
                          'Flat Price: ₹${discountValue.toStringAsFixed(2)} (Original ₹${originalPrice.toStringAsFixed(2)})';
                    } else {
                      discountDetails = 'Offer: ${discount['discountType'] ?? 'Unknown'}';
                    }

                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      elevation: 3,
                      child: ListTile(
                        contentPadding: EdgeInsets.all(12),
                        title: Text(description, style: TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _getBadgeColor(discountType),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    discountType.toUpperCase(),
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text('$productType • ₹${originalPrice.toStringAsFixed(2)}'),
                              ],
                            ),
                            SizedBox(height: 6),
                            Text(discountDetails),
                            SizedBox(height: 4),
                            Text('Valid Until: $validUntil'),
                            Text('Distance: $distance km'),
                          ],
                        ),
                        trailing: Text(shopName, textAlign: TextAlign.center),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
