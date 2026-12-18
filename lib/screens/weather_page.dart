import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/city_catalog.dart';
import '../data/weather_api.dart';
import '../data/weather_cache_repository.dart';
import '../models/weather_snapshot.dart';

/// หน้าข้อมูลอากาศ: เลือกเมืองจาก City Catalog แล้วแสดง
/// สถานะกำลังโหลด ข้อมูล หรือข้อผิดพลาด
///
/// ถ้ามี [cache]: ดึงสำเร็จ → บันทึกลง weather_cache;
/// ออฟไลน์ / timeout → แสดงข้อมูลที่บันทึกไว้ของเมืองที่เลือก พร้อมป้ายและเวลาที่ดึง
class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key, this.api, this.cache});

  final WeatherApi? api;
  final WeatherCacheRepository? cache;

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  late final WeatherApi _api = widget.api ?? WeatherApi.fromEnvironment();

  CatalogCity _city = cityCatalog.first;
  bool _loading = false;
  WeatherSnapshot? _snapshot;

  /// true เมื่อ [_snapshot] มาจาก weather_cache ไม่ใช่จาก API
  bool _fromCache = false;
  String? _error;

  /// คำเตือนรอง เช่น ออฟไลน์อยู่ หรือบันทึก cache ไม่สำเร็จ
  String? _notice;

  /// เพิ่มทุกครั้งที่เริ่มคำขอใหม่ เพื่อทิ้งผลของคำขอเก่า (เช่นเปลี่ยนเมืองระหว่างโหลด)
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _isCurrent(int id) => mounted && id == _requestId;

  Future<void> _load() async {
    final id = ++_requestId;
    final city = _city;
    // ล้างข้อมูลเดิมทุกครั้ง: เปลี่ยนเมืองแล้วต้องไม่แสดงข้อมูลเมืองก่อน
    setState(() {
      _loading = true;
      _snapshot = null;
      _fromCache = false;
      _error = null;
      _notice = null;
    });
    try {
      final snapshot = await _api.fetchCurrent(city);
      String? notice;
      final cache = widget.cache;
      if (cache != null) {
        try {
          await cache.save(snapshot);
        } catch (_) {
          // แสดงข้อมูลสดต่อ แต่แจ้งว่าบันทึกไม่ได้ และไม่ติดป้าย cache
          notice = 'บันทึกข้อมูลลงเครื่องไม่สำเร็จ';
        }
      }
      if (!_isCurrent(id)) return;
      setState(() {
        _snapshot = snapshot;
        _notice = notice;
      });
    } on WeatherException catch (e) {
      final offline = e.kind == WeatherErrorKind.offline ||
          e.kind == WeatherErrorKind.timeout;
      if (offline && widget.cache != null) {
        await _showCached(id, city, reason: e.message);
      } else {
        if (!_isCurrent(id)) return;
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (!_isCurrent(id)) return;
      setState(() => _error = 'เกิดข้อผิดพลาดที่ไม่คาดคิด');
    } finally {
      // ทุกกรณีต้องหยุดสัญลักษณ์กำลังโหลด
      if (_isCurrent(id)) setState(() => _loading = false);
    }
  }

  Future<void> _showCached(int id, CatalogCity city,
      {required String reason}) async {
    WeatherSnapshot? cached;
    try {
      cached = await widget.cache!.read(city.id);
    } catch (_) {
      cached = null;
    }
    if (!_isCurrent(id)) return;
    // ป้องกันข้อมูลผิดเมือง: ใช้เฉพาะแถวที่ city_key ตรงกับเมืองที่เลือก
    if (cached == null || cached.cityId != city.id) {
      setState(() => _error =
          '$reason\nไม่มีข้อมูลที่บันทึกไว้ของ ${city.name} จึงไม่สามารถแสดงข้อมูลเมืองนี้ได้');
      return;
    }
    setState(() {
      _snapshot = cached;
      _fromCache = true;
      _notice = reason;
    });
  }

  void _selectCity(CatalogCity? city) {
    if (city == null || city.id == _city.id) return;
    _city = city;
    _load();
  }

  Future<void> _showDbRow() async {
    final row = await widget.cache?.readRow(_city.id);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('แถวใน weather_cache'),
        content: SingleChildScrollView(
          child: SelectableText(
            row == null
                ? 'ไม่มีแถวของ ${_city.id}'
                : row.entries.map((e) => '${e.key}: ${e.value}').join('\n'),
            key: const Key('weather_db_row'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ปิด'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ข้อมูลอากาศ'),
        actions: [
          if (kDebugMode && widget.cache != null)
            IconButton(
              key: const Key('show_db_row_button'),
              tooltip: 'ดูแถวฐานข้อมูล',
              icon: const Icon(Icons.storage_outlined),
              onPressed: _showDbRow,
            ),
        ],
      ),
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
    final notice = _notice;
    return Card(
      key: Key(_fromCache ? 'weather_cached' : 'weather_data'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_fromCache)
              Chip(
                key: const Key('cached_label'),
                avatar: const Icon(Icons.cloud_off, size: 18),
                label: Text(
                    'ข้อมูลที่บันทึกไว้ · ดึงข้อมูลล่าสุด ${_formatTime(s.fetchedAtUtc)}'),
              ),
            if (notice != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(notice,
                    key: const Key('weather_notice'),
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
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

String _two(int n) => n.toString().padLeft(2, '0');

String _formatTime(DateTime utc) {
  final t = utc.toLocal();
  return '${_two(t.hour)}:${_two(t.minute)} น.';
}

String _formatLocal(DateTime utc) {
  final t = utc.toLocal();
  return '${t.day}/${t.month}/${t.year} ${_two(t.hour)}:${_two(t.minute)} น.';
}
