import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const IzerKidVoiceApp());
}

class IzerKidVoiceApp extends StatelessWidget {
  const IzerKidVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IZER KID VOICE AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF080B12),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4C8DFF),
          brightness: Brightness.dark,
        ),
        fontFamily: 'Roboto',
      ),
      home: const VoiceHomePage(),
    );
  }
}

class PitchSettings {
  static const double min = 1.0;
  static const double max = 1.65;

  static double normalize(double value) =>
      value.clamp(min, max).toDouble();
}

class VoiceHomePage extends StatefulWidget {
  const VoiceHomePage({super.key});

  @override
  State<VoiceHomePage> createState() => _VoiceHomePageState();
}

class _VoiceHomePageState extends State<VoiceHomePage> {
  static const MethodChannel _channel =
      MethodChannel('com.izer.kidvoice/audio');

  double _pitch = 1.35;
  bool _running = false;
  bool _busy = false;
  String _status = 'جاهز للتشغيل';
  String? _error;

  Future<void> _start() async {
    if (_busy || _running) return;
    setState(() {
      _busy = true;
      _error = null;
      _status = 'جارٍ طلب إذن الميكروفون...';
    });

    try {
      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        throw PlatformException(
          code: 'MIC_PERMISSION_DENIED',
          message: 'يجب السماح باستخدام الميكروفون لتشغيل المؤثر الصوتي.',
        );
      }

      setState(() => _status = 'جارٍ تشغيل المحرك الصوتي...');
      await _channel.invokeMethod<void>('start', {'pitch': _pitch});

      if (!mounted) return;
      setState(() {
        _running = true;
        _status = 'المؤثر يعمل مباشرة';
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message ?? e.code;
        _status = 'تعذر تشغيل المحرك';
        _running = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _status = 'حدث خطأ غير متوقع';
        _running = false;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = 'جارٍ إيقاف المحرك...';
    });
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException catch (e) {
      _error = e.message ?? e.code;
    } finally {
      if (mounted) {
        setState(() {
          _running = false;
          _busy = false;
          _status = 'تم إيقاف المؤثر';
        });
      }
    }
  }

  Future<void> _changePitch(double value) async {
    final next = PitchSettings.normalize(value);
    setState(() => _pitch = next);
    if (!_running) return;
    try {
      await _channel.invokeMethod<void>('setPitch', {'pitch': next});
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() => _error = e.message ?? e.code);
      }
    }
  }

  @override
  void dispose() {
    _channel.invokeMethod<void>('stop');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pitchPercent = ((_pitch - 1.0) / 0.65 * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'IZER KID VOICE AI',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  colors: [Color(0xFF172B50), Color(0xFF111827)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: const Color(0xFF29436C)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.graphic_eq_rounded,
                      size: 64, color: Color(0xFF70B7FF)),
                  const SizedBox(height: 12),
                  const Text(
                    'مؤثر صوت كرتوني مباشر',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'تحدث عبر الميكروفون واسمع النبرة المعدّلة فورياً',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey.shade100),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _running ? Icons.circle : Icons.circle_outlined,
                          color: _running ? Colors.greenAccent : Colors.white54,
                          size: 12,
                        ),
                        const SizedBox(width: 9),
                        Text(_status),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _sectionCard(
              title: 'درجة النبرة',
              icon: Icons.tune_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${_pitch.toStringAsFixed(2)}×',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF80BFFF),
                    ),
                  ),
                  Slider(
                    value: _pitch,
                    min: PitchSettings.min,
                    max: PitchSettings.max,
                    divisions: 13,
                    label: '${_pitch.toStringAsFixed(2)}×',
                    onChanged: _busy ? null : _changePitch,
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('طبيعي'),
                      Text('كرتوني مرتفع'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      _preset('خفيف', 1.15),
                      _preset('مرح', 1.35),
                      _preset('كرتوني', 1.55),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'مستوى الضبط: $pitchPercent%',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey.shade200),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 62,
              child: FilledButton.icon(
                onPressed: _busy ? null : (_running ? _stop : _start),
                icon: Icon(
                  _running ? Icons.stop_circle_outlined : Icons.mic_rounded,
                  size: 26,
                ),
                label: Text(
                  _busy
                      ? 'يرجى الانتظار...'
                      : (_running ? 'إيقاف تغيير الصوت' : 'ابدأ تغيير الصوت'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor:
                      _running ? const Color(0xFFB93848) : const Color(0xFF2468D8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF4B1F29),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.redAccent.withOpacity(.5)),
                ),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            ],
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF171D27),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ملاحظات الاستخدام',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('• استخدم سماعات الرأس للحصول على أفضل نتيجة.'),
                  Text('• اسمح للتطبيق بالوصول إلى الميكروفون.'),
                  Text('• يعمل الصوت داخل التطبيق فقط، ولا يغيّر صوت المكالمات أو التطبيقات الأخرى.'),
                  Text('• المعالجة محلية ولا يتم إرسال صوتك إلى الإنترنت.'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preset(String label, double value) {
    return OutlinedButton(
      onPressed: _busy ? null : () => _changePitch(value),
      child: Text(label),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF151B25),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF2B3545)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF80BFFF)),
              const SizedBox(width: 9),
              Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}