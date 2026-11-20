import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../api.dart';
import '../session.dart';
import '../utils.dart';

/// Asal OTP login/signup — SMS FinPayUltra se jaata hai (Findit wala pakka raasta).
/// Naye number par OTP verify hote hi account khud ban jata hai; signup mode
/// me naam/firm bhi saath me save ho jati hai.
class LoginScreen extends StatefulWidget {
  final bool signup;
  const LoginScreen({super.key, this.signup = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _firmCtrl = TextEditingController();
  late bool _signup;
  bool _otpSent = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _signup = widget.signup;
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _nameCtrl.dispose();
    _firmCtrl.dispose();
    super.dispose();
  }

  String get _number => _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');

  Future<void> _send() async {
    if (_signup && _nameCtrl.text.trim().length < 3) {
      setState(() => _error = 'Apna naam daliye (account isi naam se banega).');
      return;
    }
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
      // Signup: naam/firm khaali ho to save kar do (purani profile na badle)
      if (_signup) {
        final fields = <String, dynamic>{};
        if (r.user.name.isEmpty && _nameCtrl.text.trim().isNotEmpty) {
          fields['name'] = _nameCtrl.text.trim();
        }
        if (r.user.firmName.isEmpty && _firmCtrl.text.trim().isNotEmpty) {
          fields['firmName'] = _firmCtrl.text.trim();
        }
        if (fields.isNotEmpty) {
          try {
            final u = await saveProfile(r.token, fields);
            await session.setUser(u);
          } catch (_) {
            // Naam save na ho to bhi login poora hai — profile se baad me bhar sakte hain
          }
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_signup
              ? 'Account ban gaya! Swagat hai BidMitra me.'
              : 'Login ho gaya! Swagat hai BidMitra me.')));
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

  Widget _modeTab(String label, bool signupMode) {
    final active = _signup == signupMode;
    return GestureDetector(
      onTap: _otpSent || _busy
          ? null
          : () => setState(() {
                _signup = signupMode;
                _error = null;
              }),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? const Color(Brand.royal) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : const Color(Brand.secondary))),
      ),
    );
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
          Text(
              _signup
                  ? 'Naya account banaiye — naam aur mobile number daliye, OTP SMS se aayega aur account khud ban jayega.'
                  : 'Login karke apni business profile, alerts aur bids ek jagah rakhiye.',
              style: const TextStyle(
                  fontSize: 13, color: Color(Brand.secondary), height: 1.5)),
          const SizedBox(height: 18),
          // Login / Sign Up badalne ka toggle
          Container(
            decoration: BoxDecoration(
                color: const Color(Brand.bg),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(Brand.border))),
            child: Row(
              children: [
                Expanded(child: _modeTab('Login', false)),
                Expanded(child: _modeTab('Sign Up', true)),
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (_signup) ...[
            const Text('Aapka Naam',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.navy))),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              enabled: !_otpSent,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                prefixIcon:
                    const Icon(PhosphorIconsRegular.user, size: 19),
                hintText: 'Apna poora naam',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Firm / Business Ka Naam (chahein to)',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(Brand.navy))),
            const SizedBox(height: 8),
            TextField(
              controller: _firmCtrl,
              enabled: !_otpSent,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                prefixIcon:
                    const Icon(PhosphorIconsRegular.buildings, size: 19),
                hintText: 'Firm ka naam (baad me bhi bhar sakte hain)',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
          ],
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
                style: TextStyle(fontSize: 12, color: Color(Brand.muted))),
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
                      const TextStyle(fontSize: 12, color: Color(0xFF991B1B))),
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
                    : (_otpSent
                        ? (_signup ? 'Account Banaiye' : 'Login Kijiye')
                        : 'OTP Bhejiye'),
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
            style: TextStyle(fontSize: 12, color: Color(Brand.muted)),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
