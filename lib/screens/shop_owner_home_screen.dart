import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import 'add_discount_screen.dart';
import 'shop_owner_screen.dart';
import 'package:intl/intl.dart';

class ShopOwnerHomeScreen extends StatefulWidget {
  final String shopId;

  ShopOwnerHomeScreen({required this.shopId});

  @override
  _ShopOwnerHomeScreenState createState() => _ShopOwnerHomeScreenState();
}

class _ShopOwnerHomeScreenState extends State<ShopOwnerHomeScreen> {
  final FirestoreService firestore = FirestoreService();
  List<Map<String, dynamic>> discounts = [];
  String filter = '';
  bool isLoading = true;

  String sortBy = 'Expiry Date';
  bool isDescending = true;

  final List<String> sortOptions = [
    'Expiry Date',
    'Original Price',
    'Discounted Price',
    'Discount Value',
  ];

  Map<String, dynamic>? shopDetails;
  int shopCount = 0;

  @override
  void initState() {
    super.initState();
    loadDiscounts();
    loadShopDetails();
  }

  Future<void> loadDiscounts() async {
    final all = await firestore.getDiscountsForShop(widget.shopId);
    setState(() {
      discounts = all;
      isLoading = false;
    });
  }

  Future<void> loadShopDetails() async {
  final allShops = await firestore.getAllShops();
  final currentShop = allShops.firstWhere(
    (s) => s['id'] == widget.shopId,
    orElse: () => {},
  );

  setState(() {
    shopDetails = currentShop.isEmpty ? null : currentShop;
    shopCount = allShops.length;
  });
}


  void deleteDiscount(String id) async {
    await firestore.deleteDiscount(id);
    loadDiscounts();
  }

  void editDiscount(Map<String, dynamic> discount) async {
    final controllerProduct =
        TextEditingController(text: discount['productType']);
    final controllerDesc =
        TextEditingController(text: discount['description']);
    final controllerDate = TextEditingController(
      text: DateFormat('yyyy-MM-dd')
          .format(DateTime.parse(discount['validUntil'])),
    );

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Edit Discount'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: controllerProduct, decoration: InputDecoration(labelText: 'Product Type')),
            TextField(controller: controllerDesc, decoration: InputDecoration(labelText: 'Description')),
            TextField(controller: controllerDate, decoration: InputDecoration(labelText: 'Valid Until (yyyy-MM-dd)')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await firestore.updateDiscount(
                discountId: discount['id'],
                productType: controllerProduct.text,
                description: controllerDesc.text,
                validUntil: DateFormat('yyyy-MM-dd').parse(controllerDate.text),
              );
              Navigator.pop(context);
              loadDiscounts();
            },
            child: Text('Save'),
          ),
        ],
      ),
    );
  }

  String _formatDiscount(Map<String, dynamic> discount) {
    final type = discount['discountType'] ?? '';
    final value = discount['discountValue']?.toString() ?? '';

    switch (type) {
      case 'Percentage Off':
        return '$value% off';
      case 'Buy One Get One':
        return 'Buy 1 Get $value Free';
      case 'Cashback':
        return '₹$value Cashback';
      case 'Flat Rate':
        return 'Flat ₹$value off';
      default:
        return value;
    }
  }

  Widget _badge(DateTime validUntil) {
    final now = DateTime.now();
    final expired = validUntil.isBefore(now);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: expired ? Colors.red : Colors.green,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        expired ? 'Expired' : 'Active',
        style: TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }

  List<Map<String, dynamic>> _sortDiscounts(List<Map<String, dynamic>> input) {
    List<Map<String, dynamic>> sorted = [...input];

    switch (sortBy) {
      case 'Expiry Date':
        sorted.sort((a, b) => DateTime.parse(a['validUntil'])
            .compareTo(DateTime.parse(b['validUntil'])));
        break;
      case 'Original Price':
        sorted.sort((a, b) =>
            (a['originalPrice'] ?? 0).compareTo(b['originalPrice'] ?? 0));
        break;
      case 'Discounted Price':
        sorted.sort((a, b) =>
            (a['discountedPrice'] ?? 99999).compareTo(b['discountedPrice'] ?? 99999));
        break;
      case 'Discount Value':
        sorted.sort((a, b) =>
            (int.tryParse(a['discountValue'] ?? '0') ?? 0)
                .compareTo(int.tryParse(b['discountValue'] ?? '0') ?? 0));
        break;
    }
    if (isDescending) sorted = sorted.reversed.toList();
    return sorted;
  }

  void _showProfileDialog() {
  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: Text('Shop Owner Profile'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Name: ${shopDetails?['ownerName'] ?? 'Shop Owner'}'),
          SizedBox(height: 6),
          Text('Shop Name: ${shopDetails?['name'] ?? 'N/A'}'),
          SizedBox(height: 6),
          Text('Shops Registered: $shopCount'),
          SizedBox(height: 10),
          ElevatedButton.icon(
            icon: Icon(Icons.add_business),
            label: Text('Register Another Shop'),
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ShopOwnerScreen()),
              );
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Close'),
        ),
      ],
    ),
  );
}


  @override
  Widget build(BuildContext context) {
    final filtered = filter.isEmpty
        ? discounts
        : discounts.where((d) => d['productType']
                .toString()
                .toLowerCase()
                .contains(filter.toLowerCase()))
            .toList();

    final sortedDiscounts = _sortDiscounts(filtered);

    return Scaffold(
      appBar: AppBar(
        title: Text('Shop Discounts'),
        actions: [
          IconButton(
            icon: Icon(Icons.account_circle),
            onPressed: _showProfileDialog,
          )
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : Padding(
              padding: EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Filter by Product Type',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (val) {
                      setState(() {
                        filter = val;
                      });
                    },
                  ),
                  SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: sortBy,
                          decoration: InputDecoration(
                            labelText: 'Sort by',
                            border: OutlineInputBorder(),
                          ),
                          items: sortOptions
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              sortBy = val!;
                              isDescending = true;
                            });
                          },
                        ),
                      ),
                      IconButton(
                        icon: Icon(isDescending
                            ? Icons.arrow_downward
                            : Icons.arrow_upward),
                        tooltip: isDescending ? 'Descending' : 'Ascending',
                        onPressed: () {
                          setState(() {
                            isDescending = !isDescending;
                          });
                        },
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Expanded(
                    child: sortedDiscounts.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.local_offer_outlined,
                                    size: 80, color: Colors.grey),
                                SizedBox(height: 10),
                                Text(
                                  'No discounts added yet!',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Start adding discounts to attract customers.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: sortedDiscounts.length,
                            itemBuilder: (_, index) {
                              final d = sortedDiscounts[index];
                              final validUntil =
                                  DateTime.parse(d['validUntil']);
                              final originalPrice = d['originalPrice'] ?? '';
                              final discountedPrice = d['discountedPrice'];
                              final isPercentage =
                                  d['discountType'] == 'Percentage Off';

                              return Card(
                                child: ListTile(
                                  title: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(d['productType'] ?? ''),
                                      _badge(validUntil),
                                    ],
                                  ),
                                  subtitle: Text(
                                    'Description: ${d['description']}\n'
                                    'Valid until: ${validUntil.toLocal().toString().split(" ").first}\n'
                                    'Offer: ${_formatDiscount(d)}\n'
                                    'Original Price: ₹$originalPrice\n'
                                    '${isPercentage && discountedPrice != null ? 'Discounted Price: ₹$discountedPrice' : ''}',
                                  ),

                                  isThreeLine: true,
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                          icon: Icon(Icons.edit),
                                          onPressed: () => editDiscount(d)),
                                      IconButton(
                                          icon: Icon(Icons.delete),
                                          onPressed: () =>
                                              deleteDiscount(d['id'])),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => AddDiscountScreen(shopId: widget.shopId)),
          ).then((_) => loadDiscounts());
        },
        child: Icon(Icons.add),
        tooltip: 'Add Discount',
      ),
    );
  }
}
