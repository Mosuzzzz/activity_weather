import 'package:flutter/material.dart';

import 'data/city_catalog.dart';

/// หน้าจอหลักฐาน Act 1: แสดงเมือง พิกัด แหล่งอ้างอิง และผลตรวจช่วงค่า
/// รันด้วย: flutter run -t lib/act1_city_catalog_demo.dart
void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: CityCatalogScreen(),
  ));
}

bool _inRange(CatalogCity c) =>
    c.latitude >= -90 &&
    c.latitude <= 90 &&
    c.longitude >= -180 &&
    c.longitude <= 180;

class CityCatalogScreen extends StatelessWidget {
  const CityCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Act 1: City Catalog')),
      body: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: cityCatalog.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final c = cityCatalog[i];
          final ok = _inRange(c);
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('Latitude:  ${c.latitude}'),
                  Text('Longitude: ${c.longitude}'),
                  const SizedBox(height: 4),
                  Text('แหล่งอ้างอิง: ${c.sourceUrl}'),
                  Text('แหล่งเทียบ: ${c.crossCheckUrl}'),
                  const SizedBox(height: 4),
                  Text(
                    ok ? '✓ พิกัดอยู่ในช่วงที่ถูกต้อง' : '✗ พิกัดเกินช่วง',
                    style: TextStyle(color: ok ? Colors.green : Colors.red),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
