import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';

class AddDiscountScreen extends StatefulWidget {
  final String shopId;

  AddDiscountScreen({required this.shopId});

  @override
  _AddDiscountScreenState createState() => _AddDiscountScreenState();
}

class _AddDiscountScreenState extends State<AddDiscountScreen> {
  final productController = TextEditingController();
  final descController = TextEditingController();
  final dateController = TextEditingController();
  final valueController = TextEditingController();
  final originalPriceController = TextEditingController();

  final firestore = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  String selectedType = 'Percentage Off';
  final List<String> discountTypes = [
    'Percentage Off',
    'Buy One Get One',
    'Cashback',
    'Flat Rate',
  ];

  bool isInteger(String value) => int.tryParse(value) != null;

  @override
  void dispose() {
    productController.dispose();
    descController.dispose();
    dateController.dispose();
    valueController.dispose();
    originalPriceController.dispose();
    super.dispose();
  }

  @override
  @override
Widget build(BuildContext context) {
  bool isPercentage = selectedType == 'Percentage Off';

  return Scaffold(
    appBar: AppBar(title: Text('Add Discount')),
    body: SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: productController,
              decoration: InputDecoration(labelText: 'Product Type'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            SizedBox(height: 15),

            TextFormField(
              controller: descController,
              decoration: InputDecoration(labelText: 'Description'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            SizedBox(height: 15),

            TextFormField(
              controller: dateController,
              decoration:
                  InputDecoration(labelText: 'Valid Until (yyyy-MM-dd)'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Required';
                try {
                  DateFormat('yyyy-MM-dd').parse(value.trim());
                  return null;
                } catch (e) {
                  return 'Enter a valid date';
                }
              },
            ),
            SizedBox(height: 15),

            DropdownButtonFormField<String>(
              value: selectedType,
              items: discountTypes
                  .map((type) => DropdownMenuItem(
                        value: type,
                        child: Text(type),
                      ))
                  .toList(),
              onChanged: (val) {
                setState(() {
                  selectedType = val!;
                });
              },
              decoration: InputDecoration(labelText: 'Discount Type'),
            ),
            SizedBox(height: 15),

            TextFormField(
              controller: valueController,
              decoration: InputDecoration(
                labelText:
                    'Discount Value (${isPercentage ? "%" : "₹"})',
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter a value';
                }
                if (!isInteger(value.trim())) {
                  return 'Only integers allowed';
                }
                return null;
              },
            ),
            SizedBox(height: 15),

            TextFormField(
              controller: originalPriceController,
              decoration: InputDecoration(labelText: 'Original Price (₹)'),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter original price';
                }
                if (!isInteger(value.trim())) {
                  return 'Only integers allowed';
                }
                return null;
              },
            ),
            SizedBox(height: 30),

            Center(
              child: ElevatedButton(
                child: Text('Add Discount'),
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;

                  final discountId = Uuid().v4();
                  final originalPrice =
                      int.parse(originalPriceController.text.trim());
                  final discountValue =
                      int.parse(valueController.text.trim());

                  int? discountedPrice;

                  if (selectedType == 'Percentage Off') {
                    discountedPrice =
                        (originalPrice * (1 - discountValue / 100)).round();
                  }

                  await firestore.addDiscount(
                    discountId: discountId,
                    shopId: widget.shopId,
                    productType: productController.text.trim(),
                    description: descController.text.trim(),
                    validUntil: DateFormat('yyyy-MM-dd')
                        .parse(dateController.text.trim()),
                    discountType: selectedType,
                    discountValue: discountValue.toString(),
                    originalPrice: originalPrice,
                    discountedPrice: discountedPrice,
                  );

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Discount Added')),
                  );
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}