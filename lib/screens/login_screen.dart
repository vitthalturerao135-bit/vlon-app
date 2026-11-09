import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:vlon/vlon_colors.dart';
import 'package:vlon/widgets/custom_snackbar.dart';
import 'package:vlon/services/user_service.dart';
import 'package:vlon/screens/home_screen.dart';
import 'package:vlon/screens/admin/admin_home_screen.dart';
import 'package:vlon/screens/vendor/vendor_home_screen.dart';
import 'package:vlon/screens/delivery/delivery_home_screen.dart';
// TODO: check the real file/class name of your signup screen and fix this line.
import 'package:vlon/screens/signup_screen.dart';

// Web client ID (client_type 3) from android/app/google-services.json.
// google_sign_in v7 needs it as serverClientId so the ID token works with Firebase.
const String _kWebClientId =
    '501867177433-m4j18u8pb7a2264vv57bqiuif18tdhtc.apps.googleusercontent.com';

// One login screen for everybody. After sign-in the role stored in
// users/{uid}.role decides where the user lands:
//   admin -> AdminHomeScreen, vendor -> VendorHomeScreen,
//   delivery -> DeliveryHomeScreen, anything else -> customer HomeScreen.
// NOTE: this routing is only UX. Real protection must come from Firestore rules.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final UserService _userService = UserService();
  bool _isLoading = false;
  bool _obscurePassword = true;

  // google_sign_in v7: initialize() must run once before authenticate().
  static bool _googleInitialized = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Reads users/{uid}.role and opens the right home screen.
  // If the read fails or there is no role, the user is treated as a customer.
  Future<void> _routeByRole(String uid) async {
    String? role;
    try {
      role = await _userService.getUserRole(uid);
    } catch (e) {
      debugPrint('Login: could not read role: $e');
    }

    final Widget target;
    switch (role) {
      case 'admin':
        target = const AdminHomeScreen();
        break;
      case 'vendor':
        target = const VendorHomeScreen();
        break;
      case 'delivery':
        target = const DeliveryHomeScreen();
        break;
      default:
        target = const HomeScreen();
    }

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => target),
      (route) => false,
    );
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showError('Please enter a valid email');
      return;
    }
    if (password.isEmpty) {
      _showError('Please enter your password');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _routeByRole(cred.user!.uid);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showError(_friendlyErrorMessage(e.code));
    } catch (e) {
      if (!mounted) return;
      _showError('Something went wrong. Please try again');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Google Sign-In flow:
  // 1. Google account chooser -> Google gives us an ID token
  // 2. Turn the token into a Firebase credential
  // 3. Firebase verifies it and signs the user in
  // 4. If users/{uid} does not exist yet, create it as a customer
  // 5. Route by role
  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(serverClientId: _kWebClientId);
        _googleInitialized = true;
      }

      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate();
      final String? idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        if (!mounted) return;
        _showError('Google sign-in failed. Please try again');
        return;
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final cred =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = cred.user!;

      await _createCustomerDocIfMissing(user);
      await _routeByRole(user.uid);
    } on GoogleSignInException catch (e) {
      // User closed the chooser -> not an error, stay silent.
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      debugPrint('Google sign-in error: ${e.code} ${e.description}');
      if (!mounted) return;
      _showError('Google sign-in failed. Please try again');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showError(_friendlyErrorMessage(e.code));
    } catch (e) {
      debugPrint('Google sign-in unexpected error: $e');
      if (!mounted) return;
      _showError('Something went wrong. Please try again');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // First Google login: no users/{uid} doc exists yet, so create it.
  // Role is ALWAYS 'customer' here (the Firestore rules only allow that).
  // Adjust the field names below to match what your SignupScreen writes.
  Future<void> _createCustomerDocIfMissing(User user) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;

    await ref.set({
      'name': user.displayName ?? '',
      'email': user.email ?? '',
      'phone': '',
      'role': 'customer',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Sends Firebase's password-reset email to whatever address is typed in the
  // email field. The success message is deliberately generic so the screen
  // doesn't reveal whether an account exists for that email.
  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showError('Enter your email above, then tap Forgot password');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      CustomSnackbar().showCustomSnackbar(
        context,
        'If an account exists for this email, a reset link has been sent. Check your inbox and spam folder',
        bgColor: const Color(0xFF16A34A),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showError(_friendlyErrorMessage(e.code));
    } catch (e) {
      if (!mounted) return;
      _showError('Something went wrong. Please try again');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _friendlyErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password';
      case 'invalid-email':
        return 'Please enter a valid email';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      case 'network-request-failed':
        return 'No internet connection';
      case 'account-exists-with-different-credential':
        return 'This email is already registered. Login with your email and password';
      default:
        return 'Login failed. Please try again';
    }
  }

  void _showError(String message) {
    CustomSnackbar().showCustomSnackbar(
      context,
      message,
      bgColor: const Color(0xFFDC2626),
    );
  }

  InputDecoration _decoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: VlonColors.inputHint),
      prefixIcon: Icon(icon, color: VlonColors.accentPurple, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: VlonColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: VlonColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            const BorderSide(color: VlonColors.accentPurple, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VlonColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: VlonColors.primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.local_laundry_service_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const Center(
                  child: Text(
                    "Welcome Back",
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: VlonColors.textDark,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    "Login to continue",
                    style:
                        TextStyle(fontSize: 14, color: VlonColors.textGray),
                  ),
                ),
                const SizedBox(height: 40),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _decoration(
                      hint: "Email address", icon: Icons.email_outlined),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: _decoration(
                    hint: "Password",
                    icon: Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: VlonColors.textGray,
                        size: 20,
                      ),
                      onPressed: () {
                        setState(
                            () => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  onSubmitted: (_) => _isLoading ? null : _login(),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: _isLoading ? null : _forgotPassword,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        "Forgot password?",
                        style: TextStyle(
                          color: VlonColors.accentPurple,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: _isLoading ? null : _login,
                  child: Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: VlonColors.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: _isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.4,
                              ),
                            )
                          : const Text(
                              "Login",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: const [
                    Expanded(child: Divider(color: VlonColors.inputBorder)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        "or",
                        style: TextStyle(
                            fontSize: 12.5, color: VlonColors.textGray),
                      ),
                    ),
                    Expanded(child: Divider(color: VlonColors.inputBorder)),
                  ],
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _isLoading ? null : _signInWithGoogle,
                  child: Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: VlonColors.inputBorder),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.g_mobiledata_rounded,
                            size: 32, color: VlonColors.accentPurple),
                        SizedBox(width: 6),
                        Text(
                          "Continue with Google",
                          style: TextStyle(
                            color: VlonColors.textDark,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const SignupScreen()),
                      );
                    },
                    child: const Text(
                      "New here? Create an account",
                      style: TextStyle(
                        color: VlonColors.accentPurple,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}