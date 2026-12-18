import 'package:flutter/material.dart';

import '../data/city_catalog.dart';
import '../data/weather_api.dart';
import '../models/weather_snapshot.dart';

/// หน้าข้อมูลอากาศ: เลือกเมืองจาก City Catalog แล้วแสดง
/// สถานะกำลังโหลด ข้อมูล หรือข้อผิดพลาด
class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key, this.api});

  final WeatherApi? api;

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  late final WeatherApi _api = widget.api ?? WeatherApi.fromEnvironment();

  CatalogCity _city = cityCatalog.first;
  bool _loading = false;
  WeatherSnapshot? _snapshot;
  String? _error;

  /// เพิ่มทุกครั้งที่เริ่มคำขอใหม่ เพื่อทิ้งผลของคำขอเก่า (เช่นเปลี่ยนเมืองระหว่างโหลด)
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    final city = _city;
    setState(() {
      _loading = true;
      _snapshot = null;
      _error = null;
    });
    try {
      final snapshot = await _api.fetchCurrent(city);
      if (!mounted || id != _requestId) return;
      setState(() => _snapshot = snapshot);
    } on WeatherException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted || id != _requestId) return;
      setState(() => _error = 'เกิดข้อผิดพลาดที่ไม่คาดคิด');
    } finally {
      // ทุกกรณีต้องหยุดสัญลักษณ์กำลังโหลด
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  void _selectCity(CatalogCity? city) {
    if (city == null || city.id == _city.id) return;
    _city = city;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ข้อมูลอากาศ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<CatalogCity>(
            key: const Key('city_dropdown'),
            initialValue: _city,
            decoration: const InputDecoration(labelText: 'เมือง'),
            items: [
              for (final c in cityCatalog)
                DropdownMenuItem(value: c, child: Text(c.name)),
            ],
            onChanged: _loading ? null : _selectCity,
          ),
          const SizedBox(height: 24),
          _buildBody(context),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const Key('refresh_weather_button'),
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            label: const Text('ดึงข้อมูลอีกครั้ง'),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(
        key: Key('weather_loading'),
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      );
    }
    final error = _error;
    if (error != null) {
      return Card(
        key: const Key('weather_error'),
        color: Theme.of(context).colorScheme.errorContainer,
        child: ListTile(
          leading: const Icon(Icons.error_outline),
          title: const Text('ดึงข้อมูลอากาศไม่สำเร็จ'),
          subtitle: Text(error),
        ),
      );
    }
    final s = _snapshot;
    if (s == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Card(
      key: const Key('weather_data'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.cityName, style: text.titleLarge),
            const SizedBox(height: 8),
            Text('${s.temperatureC.toStringAsFixed(1)} °C',
                style: text.displaySmall),
            Text(s.description, style: text.titleMedium),
            const SizedBox(height: 12),
            Text('เวลาข้อมูล (dt): ${_formatLocal(s.observedAtUtc)}'),
            Text('ดึงข้อมูลเมื่อ: ${_formatLocal(s.fetchedAtUtc)}'),
          ],
        ),
      ),
    );
  }
}

String _formatLocal(DateTime utc) {
  final t = utc.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.day}/${t.month}/${t.year} ${two(t.hour)}:${two(t.minute)} น.';
}
