import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../session.dart';
import '../utils.dart';

/// Asal OTP login — SMS FinPayUltra se jaata hai (Findit wala pakka raasta).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  String get _number => _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');

  Future<void> _send() async {
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(_number)) {
      setState(() => _error = 'Sahi 10-digit mobile number daliye (6-9 se shuru).');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await sendOtp(_number);
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('OTP $_number par SMS se bheja gaya hai.')));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Internet se sampark nahi ho paya. Dobara koshish kijiye.';
      });
    }
  }

  Future<void> _verify() async {
    final code = _otpCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (code.length != 6) {
      setState(() => _error = '6-digit OTP code daliye.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await verifyOtp(_number, code);
      await session.setLogin(r.token, r.user);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Login ho gaya! Swagat hai BidMitra me.')));
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Internet se sampark nahi ho paya. Dobara koshish kijiye.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(Brand.navy),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        children: [
          const SizedBox(height: 8),
          const Text('BidMitra',
              style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: Color(Brand.navy))),
          const SizedBox(height: 4),
          const Text(
              'Login karke apni business profile, alerts aur bids ek jagah rakhiye.',
              style: TextStyle(
                  fontSize: 13.5, color: Color(0xFF555A6E), height: 1.5)),
          const SizedBox(height: 26),
          const Text('Mobile Number',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(Brand.navy))),
          const SizedBox(height: 8),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            enabled: !_otpSent,
            decoration: InputDecoration(
              counterText: '',
              prefixIcon: const Icon(PhosphorIconsRegular.phone, size: 19),
              prefixText: '+91  ',
              hintText: 'Apna 10-digit number',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          if (_otpSent) ...[
            const SizedBox(height: 18),
            const Text('OTP Code (SMS me aaya hai)',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.navy))),
            const SizedBox(height: 8),
            TextField(
              controller: _otpCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              autofocus: true,
              style: const TextStyle(
                  fontSize: 20, letterSpacing: 6, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                counterText: '',
                prefixIcon: const Icon(PhosphorIconsRegular.lockKey, size: 19),
                hintText: '••••••',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 6),
            const Text('Code 5 minute ke liye valid hai.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFF8A90A6))),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA))),
              child: Text(_error!,
                  style:
                      const TextStyle(fontSize: 12.5, color: Color(0xFF991B1B))),
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _busy ? null : (_otpSent ? _verify : _send),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(Brand.royal),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
                _busy
                    ? 'Rukiye…'
                    : (_otpSent ? 'Login Kijiye' : 'OTP Bhejiye'),
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          if (_otpSent) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _otpSent = false;
                            _otpCtrl.clear();
                            _error = null;
                          }),
                  child: const Text('Number badliye'),
                ),
                TextButton(
                  onPressed: _busy ? null : _send,
                  child: const Text('OTP dobara bhejiye'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bina login ke dekhiye →',
                style: TextStyle(
                    color: Color(Brand.teal), fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Aage badhkar aap BidMitra ki shartein aur privacy policy se sehmat hain.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: Color(0xFF8A90A6)),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
