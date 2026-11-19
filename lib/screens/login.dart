import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../utils.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();

  void _comingSoon(String what) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '$what jald aa raha hai. Abhi bina login ke saare live tender dekh sakte hain.')));
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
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
          const Text('Login karke apne tender, alerts aur bids ek jagah rakhiye.',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF555A6E), height: 1.5)),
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
            decoration: InputDecoration(
              counterText: '',
              prefixIcon: const Icon(PhosphorIconsRegular.phone, size: 19),
              prefixText: '+91  ',
              hintText: 'Apna 10-digit number',
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () {
              if (_phoneCtrl.text.trim().length != 10) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Kripya sahi 10-digit mobile number daliye.')));
                return;
              }
              _comingSoon('OTP login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(Brand.royal),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('OTP Bhejiye',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _comingSoon('Google login'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Continue with Google',
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: Color(Brand.navy))),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => _comingSoon('Email login'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Login with Email',
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: Color(Brand.navy))),
          ),
          const SizedBox(height: 18),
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
        ],
      ),
    );
  }
}
