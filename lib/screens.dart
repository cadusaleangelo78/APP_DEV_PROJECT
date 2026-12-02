import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'models.dart';
import 'settings_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TrackFlowLogo(),
              SizedBox(height: 24),
              SizedBox(
                width: 36,
                height: 3,
                child: LinearProgressIndicator(
                  color: green,
                  backgroundColor: mint,
                  borderRadius: BorderRadius.all(Radius.circular(3)),
                ),
              )
            ],
          ),
        ),
      );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final Future<void> Function() onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;
  final _slides = const [
    _OnboardingSlide(
      icon: Icons.receipt_long_rounded,
      eyebrow: 'KNOW YOUR MONEY',
      title: 'Every little expense, accounted for.',
      body:
          'Capture your spending as it happens and understand exactly where your money goes.',
      tint: Color(0xFFEAF6F0),
    ),
    _OnboardingSlide(
      icon: Icons.insert_chart_outlined_rounded,
      eyebrow: 'SEE THE BIG PICTURE',
      title: 'Your whole financial life, in one place.',
      body:
          'Bring your wallets, cards, income, and spending together in a view that makes sense.',
      tint: Color(0xFFEAF2F8),
    ),
    _OnboardingSlide(
      icon: Icons.auto_awesome_rounded,
      eyebrow: 'MAKE IT WORK FOR YOU',
      title: 'Feel good about what comes next.',
      body:
          'Set a simple routine, spot your patterns, and make confident choices with your money.',
      tint: Color(0xFFFBF1E7),
    ),
  ];

  Future<void> _finish() => widget.onDone();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(25, 16, 25, 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const TrackFlowLogo(compact: true),
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Skip'),
                  )
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) {
                    final item = _slides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 255,
                            height: 255,
                            decoration: BoxDecoration(
                              color: item.tint,
                              shape: BoxShape.circle,
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 192,
                                  height: 192,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .75),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Container(
                                  width: 134,
                                  height: 134,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(38),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x142D5B4C),
                                        blurRadius: 28,
                                        offset: Offset(0, 10),
                                      )
                                    ],
                                  ),
                                  child: Icon(item.icon,
                                      color: greenDark, size: 57),
                                ),
                                Positioned(
                                  right: 27,
                                  top: 45,
                                  child: _floatBadge(
                                    Icons.trending_up_rounded,
                                    const Color(0xFF2F9A82),
                                  ),
                                ),
                                Positioned(
                                  left: 20,
                                  bottom: 43,
                                  child: _floatBadge(
                                    Icons.check_rounded,
                                    const Color(0xFF52B493),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 36),
                          Eyebrow(item.eyebrow),
                          const SizedBox(height: 13),
                          Text(
                            item.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: ink,
                              fontSize: 29,
                              height: 1.18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.8,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            item.body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: muted, fontSize: 13, height: 1.65),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                children: [
                  Row(
                    children: List.generate(
                      _slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: _index == index ? 21 : 7,
                        height: 7,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color:
                              _index == index ? green : const Color(0xFFD8E3DD),
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      if (_index == _slides.length - 1) {
                        _finish();
                      } else {
                        _controller.nextPage(
                          duration: const Duration(milliseconds: 230),
                          curve: Curves.easeOut,
                        );
                      }
                    },
                    icon: Text(
                        _index == _slides.length - 1 ? 'Get started' : 'Next'),
                    label: const Icon(Icons.arrow_forward_rounded, size: 17),
                  )
                ],
              ),
              const SizedBox(height: 13),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_user_outlined, size: 14, color: muted),
                  SizedBox(width: 6),
                  Text('Your finances stay private and secure',
                      style: TextStyle(color: muted, fontSize: 10)),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _floatBadge(IconData icon, Color color) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0x172D5B4C), blurRadius: 16)
          ],
        ),
        child: Icon(icon, color: color),
      );
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.tint,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String body;
  final Color tint;
}

enum _AuthStage {
  login,
  register,
  forgotEmail,
  forgotCode,
  newPassword,
  success
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.api,
    required this.onSignedIn,
    this.startupError,
    this.onRetry,
  });

  final TrackFlowApi api;
  final ValueChanged<TrackFlowUser> onSignedIn;
  final String? startupError;
  final VoidCallback? onRetry;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  _AuthStage _stage = _AuthStage.login;
  DateTime? _dateOfBirth;
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  String? _developmentCode;

  @override
  void initState() {
    super.initState();
    if (widget.api.localOnly && !widget.api.hasLocalAccount) {
      _stage = _AuthStage.register;
    }
  }

  @override
  void dispose() {
    _fullName.dispose();
    _username.dispose();
    _email.dispose();
    _login.dispose();
    _password.dispose();
    _confirm.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _changeStage(_AuthStage stage) {
    setState(() {
      _stage = stage;
      _error = null;
    });
  }

  String? _required(String? value, String label, {int minimum = 1}) {
    if (value == null || value.trim().length < minimum) {
      return minimum > 1
          ? 'Enter at least $minimum characters.'
          : 'Enter $label.';
    }
    return null;
  }

  String? _emailValidator(String? value) {
    if (value == null ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _passwordValidator(String? value) =>
      value == null || value.length < 8 ? 'Use at least 8 characters.' : null;

  Future<void> _submit() async {
    if (_stage == _AuthStage.register && _dateOfBirth == null) {
      setState(() => _error = 'Choose your date of birth.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_stage == _AuthStage.register && _password.text != _confirm.text) {
      setState(() => _error = 'Your passwords do not match.');
      return;
    }
    if (_stage == _AuthStage.newPassword && _password.text != _confirm.text) {
      setState(() => _error = 'Your passwords do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      switch (_stage) {
        case _AuthStage.login:
          widget.onSignedIn(
              await widget.api.login(_login.text.trim(), _password.text));
          break;
        case _AuthStage.register:
          widget.onSignedIn(await widget.api.register({
            'fullName': _fullName.text.trim(),
            'username': _username.text.trim(),
            'email': _email.text.trim(),
            'password': _password.text,
            'dateOfBirth': localIsoDate(_dateOfBirth!),
            'phone': _phone.text.trim(),
          }));
          break;
        case _AuthStage.forgotEmail:
          final response =
              await widget.api.requestResetCode(_email.text.trim());
          setState(() {
            _developmentCode = response['devCode'] as String?;
            _stage = _AuthStage.forgotCode;
          });
          break;
        case _AuthStage.forgotCode:
          await widget.api
              .verifyResetCode(_email.text.trim(), _code.text.trim());
          setState(() => _stage = _AuthStage.newPassword);
          break;
        case _AuthStage.newPassword:
          await widget.api.resetPassword(_email.text.trim(), _password.text);
          setState(() => _stage = _AuthStage.success);
          break;
        case _AuthStage.success:
          _changeStage(_AuthStage.login);
          break;
      }
    } on TrackFlowApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Something went wrong: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(1995, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now().subtract(const Duration(days: 1)),
    );
    if (date != null) {
      setState(() {
        _dateOfBirth = date;
        _error = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == _AuthStage.success) {
      return _buildSuccess();
    }
    final registration = _stage == _AuthStage.register;
    final forgot = _stage == _AuthStage.forgotEmail ||
        _stage == _AuthStage.forgotCode ||
        _stage == _AuthStage.newPassword;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > 760;
            return Row(
              children: [
                if (wide)
                  Expanded(
                    child: Container(
                      height: double.infinity,
                      padding: const EdgeInsets.all(42),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF214948), Color(0xFF1A3D42)],
                        ),
                      ),
                      child: _authArtwork(),
                    ),
                  ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 450),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                            horizontal: wide ? 44 : 25, vertical: 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!wide) ...[
                              const TrackFlowLogo(),
                              const SizedBox(height: 35),
                            ],
                            if (widget.startupError != null &&
                                _stage == _AuthStage.login)
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF5F2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                        child: Text(widget.startupError!,
                                            style: const TextStyle(
                                                color: expenseColor,
                                                fontSize: 12))),
                                    TextButton(
                                        onPressed: widget.onRetry,
                                        child: const Text('Retry')),
                                  ],
                                ),
                              ),
                            Eyebrow(
                              registration
                                  ? 'LET’S GET YOU STARTED'
                                  : forgot
                                      ? 'ACCOUNT RECOVERY'
                                      : 'WELCOME BACK',
                            ),
                            const SizedBox(height: 9),
                            Text(
                              registration
                                  ? 'Create your account'
                                  : _stage == _AuthStage.forgotEmail
                                      ? 'Reset your password'
                                      : _stage == _AuthStage.forgotCode
                                          ? 'Check your inbox'
                                          : _stage == _AuthStage.newPassword
                                              ? 'Choose a new password'
                                              : 'Good to see you.',
                              style: const TextStyle(
                                color: ink,
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.7,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              registration
                                  ? 'Your money story starts with a few details.'
                                  : widget.api.localOnly && !forgot
                                      ? 'Sign in to your profile stored on this device.'
                                  : _stage == _AuthStage.forgotCode
                                      ? 'Enter the six-digit verification code.'
                                      : _stage == _AuthStage.newPassword
                                          ? 'Create a strong password you have not used before.'
                                          : forgot
                                              ? 'We’ll send a verification code to your registered email.'
                                              : 'Sign in to pick up right where you left off.',
                              style: const TextStyle(
                                  color: muted, fontSize: 12, height: 1.5),
                            ),
                            const SizedBox(height: 24),
                            Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (registration) ...[
                                    TextFormField(
                                      controller: _fullName,
                                      decoration: const InputDecoration(
                                          labelText: 'Full name',
                                          prefixIcon:
                                              Icon(Icons.person_outline)),
                                      textCapitalization:
                                          TextCapitalization.words,
                                      validator: (value) => _required(
                                          value, 'your name',
                                          minimum: 2),
                                    ),
                                    const SizedBox(height: 13),
                                    TextFormField(
                                      controller: _username,
                                      decoration: const InputDecoration(
                                          labelText: 'Username',
                                          prefixIcon:
                                              Icon(Icons.alternate_email)),
                                      validator: (value) {
                                        if (value == null ||
                                            !RegExp(r'^[a-zA-Z0-9_]{3,24}$')
                                                .hasMatch(value)) {
                                          return 'Use 3–24 letters, numbers, or underscores.';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 13),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(11),
                                      onTap: _pickDate,
                                      child: InputDecorator(
                                        decoration: InputDecoration(
                                          labelText: 'Date of birth',
                                          prefixIcon: const Icon(
                                              Icons.calendar_today_outlined),
                                          errorText: _dateOfBirth == null &&
                                                  _error ==
                                                      'Choose your date of birth.'
                                              ? _error
                                              : null,
                                        ),
                                        child: Text(
                                          _dateOfBirth == null
                                              ? 'Choose your date of birth'
                                              : formatDate(
                                                  localIsoDate(_dateOfBirth!)),
                                          style: TextStyle(
                                              color: _dateOfBirth == null
                                                  ? muted
                                                  : ink,
                                              fontSize: 13),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 13),
                                  ],
                                  if (_stage == _AuthStage.login)
                                    TextFormField(
                                      controller: _login,
                                      decoration: const InputDecoration(
                                          labelText: 'Email or username',
                                          prefixIcon: Icon(Icons.mail_outline)),
                                      validator: (value) =>
                                          _required(value, 'your email'),
                                      textInputAction: TextInputAction.next,
                                    ),
                                  if (_stage == _AuthStage.forgotEmail ||
                                      registration)
                                    TextFormField(
                                      controller: _email,
                                      keyboardType: TextInputType.emailAddress,
                                      decoration: const InputDecoration(
                                          labelText: 'Email address',
                                          hintText: 'you@example.com',
                                          prefixIcon: Icon(Icons.mail_outline)),
                                      validator: _emailValidator,
                                    ),
                                  if (registration) ...[
                                    const SizedBox(height: 13),
                                    TextFormField(
                                      controller: _phone,
                                      keyboardType: TextInputType.phone,
                                      decoration: const InputDecoration(
                                          labelText: 'Phone number',
                                          prefixIcon:
                                              Icon(Icons.phone_outlined)),
                                      validator: (value) => _required(
                                          value, 'a phone number',
                                          minimum: 7),
                                    ),
                                  ],
                                  if (_stage == _AuthStage.forgotCode)
                                    TextFormField(
                                      controller: _code,
                                      keyboardType: TextInputType.number,
                                      maxLength: 6,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'Six-digit code',
                                        prefixIcon:
                                            Icon(Icons.verified_user_outlined),
                                        counterText: '',
                                      ),
                                      validator: (value) => value?.length == 6
                                          ? null
                                          : 'Enter all six digits.',
                                    ),
                                  if (_stage == _AuthStage.login ||
                                      registration ||
                                      _stage == _AuthStage.newPassword) ...[
                                    const SizedBox(height: 13),
                                    TextFormField(
                                      controller: _password,
                                      obscureText: _obscure,
                                      decoration: InputDecoration(
                                        labelText: registration ||
                                                _stage == _AuthStage.newPassword
                                            ? 'Password'
                                            : 'Password',
                                        prefixIcon:
                                            const Icon(Icons.lock_outline),
                                        suffixIcon: IconButton(
                                          onPressed: () => setState(
                                              () => _obscure = !_obscure),
                                          icon: Icon(_obscure
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined),
                                        ),
                                      ),
                                      validator: (value) => _stage ==
                                              _AuthStage.login
                                          ? _required(value, 'your password')
                                          : _passwordValidator(value),
                                      textInputAction: TextInputAction.next,
                                    ),
                                  ],
                                  if (registration ||
                                      _stage == _AuthStage.newPassword) ...[
                                    const SizedBox(height: 13),
                                    TextFormField(
                                      controller: _confirm,
                                      obscureText: _obscure,
                                      decoration: const InputDecoration(
                                          labelText: 'Confirm password',
                                          prefixIcon: Icon(Icons.lock_outline)),
                                      validator: _passwordValidator,
                                    ),
                                  ],
                                  if (_error != null) ...[
                                    const SizedBox(height: 12),
                                    _errorBox(_error!),
                                  ],
                                  if (_developmentCode != null &&
                                      _stage == _AuthStage.forgotCode) ...[
                                    const SizedBox(height: 10),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _code.text = _developmentCode!,
                                      icon: const Icon(Icons.developer_mode,
                                          size: 16),
                                      label: Text(
                                          'Local development code: $_developmentCode'),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  FilledButton(
                                    onPressed: _busy ? null : _submit,
                                    child: _busy
                                        ? const SizedBox(
                                            width: 19,
                                            height: 19,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white),
                                          )
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(_stage == _AuthStage.login
                                                  ? 'Sign in'
                                                  : registration
                                                      ? 'Create account'
                                                      : _stage ==
                                                              _AuthStage
                                                                  .forgotEmail
                                                          ? 'Send verification code'
                                                          : _stage ==
                                                                  _AuthStage
                                                                      .forgotCode
                                                              ? 'Verify code'
                                                              : 'Update password'),
                                              const SizedBox(width: 7),
                                              const Icon(
                                                  Icons.arrow_forward_rounded,
                                                  size: 17),
                                            ],
                                          ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (_stage == _AuthStage.login &&
                                !widget.api.localOnly)
                              Center(
                                child: TextButton(
                                  onPressed: () =>
                                      _changeStage(_AuthStage.forgotEmail),
                                  child: const Text('Forgot password?'),
                                ),
                              ),
                            Center(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    registration
                                        ? 'Already have an account? '
                                        : _stage == _AuthStage.login
                                            ? 'New to TrackFlow? '
                                            : '',
                                    style: const TextStyle(
                                        color: muted, fontSize: 12),
                                  ),
                                  if (_stage == _AuthStage.login ||
                                      registration)
                                    TextButton(
                                      onPressed: () => _changeStage(registration
                                          ? _AuthStage.login
                                          : _AuthStage.register),
                                      child: Text(registration
                                          ? 'Sign in'
                                          : 'Create an account'),
                                    ),
                                  if (forgot)
                                    TextButton.icon(
                                      onPressed: () {
                                        _changeStage(_AuthStage.login);
                                        _password.clear();
                                        _confirm.clear();
                                      },
                                      icon: const Icon(Icons.arrow_back,
                                          size: 15),
                                      label: const Text('Back to sign in'),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSuccess() => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration:
                      const BoxDecoration(color: mint, shape: BoxShape.circle),
                  child:
                      const Icon(Icons.check_rounded, color: green, size: 36),
                ),
                const SizedBox(height: 18),
                const Text('You’re all set.',
                    style: TextStyle(
                        color: ink, fontSize: 25, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text(
                    'Your password has been updated. Sign in with your new password.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 13)),
                const SizedBox(height: 22),
                FilledButton(
                    onPressed: () => _changeStage(_AuthStage.login),
                    child: const Text('Back to sign in')),
              ],
            ),
          ),
        ),
      );

  Widget _authArtwork() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TrackFlowLogo(light: true),
          const Spacer(),
          const Eyebrow('A little more clarity, every day', light: true),
          const SizedBox(height: 18),
          const Text.rich(
            TextSpan(
              text: 'Money feels better\nwhen it ',
              children: [
                TextSpan(
                  text: 'makes sense.',
                  style: TextStyle(color: Color(0xFF80D6B6)),
                )
              ],
            ),
            style: TextStyle(
                color: Colors.white,
                fontSize: 43,
                height: 1.15,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.7),
          ),
          const SizedBox(height: 14),
          const Text(
            'A calm, clear view of your finances — so you can focus on what matters next.',
            style:
                TextStyle(color: Color(0xFFBDCEC7), fontSize: 14, height: 1.7),
          ),
          const SizedBox(height: 34),
          Container(
            width: 360,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white.withValues(alpha: .12)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('YOUR FINANCIAL OVERVIEW',
                    style: TextStyle(
                        color: Color(0xFFBBD4C8),
                        fontSize: 9,
                        letterSpacing: 1)),
                SizedBox(height: 10),
                Text('All in one place',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700)),
                Divider(color: Color(0x335CE0AE), height: 23),
                Row(children: [
                  Icon(Icons.trending_up_rounded,
                      size: 19, color: Color(0xFF80D6B6)),
                  SizedBox(width: 8),
                  Text('Spend mindfully. Save confidently.',
                      style: TextStyle(color: Color(0xFFD6E8DE), fontSize: 11)),
                ])
              ],
            ),
          ),
          const Spacer(),
          const Text('Your money, in flow.',
              style: TextStyle(color: Color(0xFFBAD0C6), fontSize: 11)),
        ],
      );

  Widget _errorBox(String message) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4F1),
          border: Border.all(color: const Color(0xFFF2D8D0)),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(message,
            style: const TextStyle(color: Color(0xFFA84D3E), fontSize: 12)),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.api,
    required this.user,
    required this.onSignOut,
    required this.onProfileUpdated,
    required this.onThemeChanged,
  });

  final TrackFlowApi api;
  final TrackFlowUser user;
  final Future<void> Function() onSignOut;
  final ValueChanged<TrackFlowUser> onProfileUpdated;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _summary = {};
  List<TrackFlowWallet> _wallets = [];
  List<TrackFlowTransaction> _transactions = [];
  TrackFlowWallet? _selectedWallet;
  String _month = localIsoDate(DateTime.now()).substring(0, 7);
  int _unreadNotifications = 0;
  String _analyticsPeriod = 'monthly';
  DateTimeRange? _customDateRange;
  final GlobalKey _walletHistoryKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _load();
  }

  int get _income => (_summary['income'] as num?)?.toInt() ?? 0;
  int get _expenses => (_summary['expenses'] as num?)?.toInt() ?? 0;
  int get _balance => (_summary['balance'] as num?)?.toInt() ?? 0;

  Future<void> _load({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final values = await Future.wait([
        widget.api.summary(),
        widget.api.transactions(),
        widget.api.reports(_month),
      ]);
      final notificationData = await widget.api.notifications();
      final summary = values[0] as Map<String, dynamic>;
      final wallets = (summary['wallets'] as List<dynamic>)
          .map((item) => TrackFlowWallet.fromJson(item as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _wallets = wallets;
        _transactions = values[1] as List<TrackFlowTransaction>;
        _unreadNotifications = (notificationData['unread'] as num).toInt();
        if (_selectedWallet != null) {
          final selected =
              wallets.where((wallet) => wallet.id == _selectedWallet!.id);
          _selectedWallet = selected.isEmpty ? null : selected.first;
        }
        _error = null;
        _loading = false;
      });
    } on TrackFlowApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
      if (error.statusCode == 401) await widget.onSignOut();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load your financial information: $error';
        _loading = false;
      });
    }
  }

  Future<void> _refresh() => _load(showSpinner: false);

  void _message(String message) {
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openTransaction({
    TrackFlowTransaction? transaction,
    String? type,
    TrackFlowWallet? wallet,
  }) async {
    if (widget.api.isReadOnlyOffline) {
      _message('Offline mode is read-only. Reconnect to change your finances.');
      return;
    }
    if (_wallets.isEmpty) {
      _message('Add a wallet before creating transactions.');
      await _openWallet();
      return;
    }
    final values = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => TransactionFormSheet(
        wallets: _wallets,
        initial: transaction,
        defaultType: type,
        defaultWallet: wallet,
      ),
    );
    if (values != null) {
      try {
        await widget.api.saveTransaction(values, id: transaction?.id);
        await _load(showSpinner: false);
        _message(transaction == null
            ? 'Transaction saved.'
            : 'Transaction updated.');
      } on TrackFlowApiException catch (error) {
        _message(error.message);
      }
    }
  }

  Future<void> _openWallet({TrackFlowWallet? wallet}) async {
    if (widget.api.isReadOnlyOffline) {
      _message('Offline mode is read-only. Reconnect to change your finances.');
      return;
    }
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => WalletFormSheet(
        api: widget.api,
        wallet: wallet,
        initialType: wallet == null ? 'debit' : null,
      ),
    );
    if (result == true) {
      await _load(showSpinner: false);
      _message(wallet == null ? 'Wallet added.' : 'Wallet updated.');
    }
  }

  Future<void> _deleteTransaction(TrackFlowTransaction transaction) async {
    if (widget.api.isReadOnlyOffline) {
      _message('Offline mode is read-only. Reconnect to change your finances.');
      return;
    }
    final accepted = await _confirm('Delete transaction?',
        'Delete “${transaction.description}”? This will update your wallet balance.');
    if (!accepted) return;
    try {
      await widget.api.deleteTransaction(transaction.id);
      await _load(showSpinner: false);
      _message('Transaction deleted.');
    } on TrackFlowApiException catch (error) {
      _message(error.message);
    }
  }

  Future<void> _deleteWallet(TrackFlowWallet wallet) async {
    if (widget.api.isReadOnlyOffline) {
      _message('Offline mode is read-only. Reconnect to change your finances.');
      return;
    }
    final accepted = await _confirm(
        'Delete wallet?', 'Delete “${wallet.name}”? This cannot be undone.');
    if (!accepted) return;
    try {
      await widget.api.deleteWallet(wallet.id);
      if (_selectedWallet?.id == wallet.id) _selectedWallet = null;
      await _load(showSpinner: false);
      _message('Wallet deleted.');
    } on TrackFlowApiException catch (error) {
      _message(error.message);
    }
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete')),
          ],
        ),
      ) ??
      false;

  Future<void> _changeMonth(int delta) async {
    final parts = _month.split('-').map(int.parse).toList();
    final next = DateTime(parts[0], parts[1] + delta);
    setState(
        () => _month = '${next.year}-${next.month.toString().padLeft(2, '0')}');
    await _load();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    return hour < 12
        ? 'morning'
        : hour < 18
            ? 'afternoon'
            : 'evening';
  }

  @override
  Widget build(BuildContext context) {
    final detail = _selectedWallet != null && _tab == 3;
    return Scaffold(
      appBar: AppBar(
        leading: detail
            ? IconButton(
                onPressed: () => setState(() => _selectedWallet = null),
                icon: const Icon(Icons.arrow_back_rounded),
              )
            : null,
        title: detail
            ? Text(_selectedWallet!.name)
            : const TrackFlowLogo(compact: true),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Notifications',
                onPressed: () async {
                  await Navigator.of(context).push<void>(MaterialPageRoute(
                      builder: (_) => NotificationsPage(api: widget.api)));
                  await _load(showSpinner: false);
                },
                icon: const Icon(Icons.notifications_none_rounded, size: 21),
              ),
              if (_unreadNotifications > 0)
                Positioned(
                  right: 7,
                  top: 7,
                  child: Container(
                    constraints:
                        const BoxConstraints(minWidth: 15, minHeight: 15),
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: const BoxDecoration(
                      color: expenseColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        _unreadNotifications > 99
                            ? '99+'
                            : '$_unreadNotifications',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 8, height: 1.2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (!widget.api.localOnly)
            IconButton(
              tooltip: 'Sign out',
              onPressed: widget.onSignOut,
              icon: const Icon(Icons.logout_rounded, size: 19),
            ),
          const SizedBox(width: 5)
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: green))
          : _error != null && _summary.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_off_outlined,
                            color: muted, size: 38),
                        const SizedBox(height: 10),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                            onPressed: _load, child: const Text('Try again')),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    if (widget.api.isOffline) _offlineBanner(),
                    if (_error != null) _errorBanner(),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _refresh,
                        color: green,
                        child: _pageBody(),
                      ),
                    ),
                  ],
                ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() {
          _tab = index;
          if (index != 3) _selectedWallet = null;
        }),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.space_dashboard_outlined),
              selectedIcon: Icon(Icons.space_dashboard_rounded),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.swap_horiz_rounded), label: 'Transactions'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded), label: 'Analytics'),
          NavigationDestination(
              icon: Icon(Icons.credit_card_outlined), label: 'Cards'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
        ],
      ),
      floatingActionButton: _tab < 2 && !detail
          && !widget.api.isReadOnlyOffline
          ? FloatingActionButton.extended(
              onPressed: () => _openTransaction(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add transaction'),
            )
          : null,
    );
  }

  Widget _offlineBanner() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: mint,
        child: Row(
          children: [
            Icon(Icons.cloud_off_outlined, color: greenDark, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.api.localOnly
                    ? 'Local-only: changes are saved securely on this device.'
                    : 'Offline: showing saved data. Connect to sync changes.',
                style: TextStyle(color: greenDark, fontSize: 12),
              ),
            ),
          ],
        ),
      );

  Widget _errorBanner() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3EF),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(_error!,
            style: const TextStyle(color: expenseColor, fontSize: 12)),
      );

  Widget _pageBody() {
    if (_tab == 0) return _dashboard();
    if (_tab == 1) return _transactionsPage();
    if (_tab == 2) return _reportsPage();
    if (_tab == 3) {
      return _selectedWallet == null
          ? _walletsPage()
          : _walletDetail(_selectedWallet!);
    }
    return SettingsScreen(
      api: widget.api,
      user: widget.user,
      onSignOut: widget.onSignOut,
      onProfileUpdated: widget.onProfileUpdated,
      onThemeChanged: widget.onThemeChanged,
    );
  }

  Widget _dashboard() {
    final firstName = widget.user.fullName.split(' ').first;
    final recent = _transactions.take(5).toList();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 19, 18, 100),
      children: [
        const Eyebrow('YOUR FINANCIAL SNAPSHOT'),
        const SizedBox(height: 8),
        Text('Good ${_greeting()}, $firstName ✦',
            style: const TextStyle(
                color: ink, fontSize: 23, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('Here’s how your money is looking today.',
            style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 17),
        _balanceBanner(),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statCard(
                'Total income',
                _income,
                Icons.trending_up_rounded,
                const Color(0xFFE8F5EE),
                incomeColor,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _statCard(
                'Total expenses',
                _expenses,
                Icons.trending_down_rounded,
                const Color(0xFFFBF0E9),
                expenseColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _quickActions(),
        const SizedBox(height: 19),
        SectionHeading('Recent transactions',
            subtitle: 'Your latest money movements',
            action: 'View all',
            onAction: () => setState(() => _tab = 1)),
        const SizedBox(height: 8),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
          child: recent.isEmpty
              ? EmptyPanel(
                  icon: Icons.receipt_long_outlined,
                  title: 'Your story starts here',
                  message: 'Add your first income or expense to see it here.',
                  action: 'Add a transaction',
                  onAction: () => _openTransaction(),
                )
              : Column(
                  children: [
                    for (final item in recent)
                      TransactionTile(
                        transaction: item,
                        onEdit: () => _openTransaction(transaction: item),
                        onDelete: () => _deleteTransaction(item),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 20),
        SectionHeading('My Bank Cards',
            subtitle: 'Your manually tracked debit and credit cards',
            action: 'See all',
            onAction: () => setState(() => _tab = 3)),
        const SizedBox(height: 8),
        if (_wallets
            .where(
                (wallet) => wallet.type == 'debit' || wallet.type == 'credit')
            .isEmpty)
          SurfaceCard(
            child: EmptyPanel(
              icon: Icons.credit_card_outlined,
              title: 'Add your first bank card',
              message:
                  'Track a debit or credit card without storing sensitive credentials.',
              action: 'Add card',
              onAction: () => _openWallet(),
            ),
          )
        else
          for (final wallet in _wallets
              .where((item) => item.type == 'debit' || item.type == 'credit')
              .take(2)) ...[
            WalletCard(
              wallet: wallet,
              compact: true,
              onTap: () => setState(() {
                _tab = 3;
                _selectedWallet = wallet;
              }),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _balanceBanner() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF286D66), Color(0xFF43A087)]),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Eyebrow('TOTAL WALLET BALANCE', light: true),
            const SizedBox(height: 12),
            Text(formatMoney(_balance),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 35,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1)),
            const SizedBox(height: 5),
            Text(
                'Across ${_wallets.length} ${_wallets.length == 1 ? 'wallet' : 'wallets'} · You’re in control of your flow',
                style: const TextStyle(color: Color(0xFFD3EADF), fontSize: 10)),
          ],
        ),
      );

  Widget _statCard(
    String title,
    int amount,
    IconData icon,
    Color tint,
    Color color,
  ) =>
      SurfaceCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 9, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text(title,
                        style: const TextStyle(color: muted, fontSize: 10))),
                Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                      color: tint, borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, color: color, size: 16),
                )
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(formatMoney(amount),
                  style: const TextStyle(
                      color: ink, fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 4),
            Text(
                title == 'Total income' ? 'Money coming in' : 'Money going out',
                style: const TextStyle(color: muted, fontSize: 9)),
          ],
        ),
      );

  Widget _quickActions() => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F7F1),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFE4EEE6)),
        ),
        child: Row(
          children: [
            const Icon(Icons.auto_awesome_outlined, color: greenDark, size: 20),
            const SizedBox(width: 9),
            const Expanded(
              child: Text('Keep your flow up to date',
                  style: TextStyle(
                      color: Color(0xFF476157),
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ),
            PopupMenuButton<String>(
              tooltip: 'Add income or expense',
              icon: const Icon(Icons.add_circle_outline, color: greenDark),
              onSelected: (value) => _openTransaction(type: value),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'income', child: Text('Add income')),
                PopupMenuItem(value: 'expense', child: Text('Add expense')),
              ],
            )
          ],
        ),
      );

  Widget _transactionsPage() {
    final query = _searchQuery.toLowerCase();
    final filtered = _transactions.where((item) {
      final matchesType = _filter == 'all' || item.type == _filter;
      final matchesQuery =
          '${item.description} ${item.category} ${item.walletName}'
              .toLowerCase()
              .contains(query);
      return matchesType && matchesQuery;
    }).toList();
    return ListView(
      key: const PageStorageKey('transactions-page'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 100),
      children: [
        const Eyebrow('YOUR MONEY MOVEMENTS'),
        const SizedBox(height: 8),
        const Text('Transactions',
            style: TextStyle(
                color: ink, fontSize: 25, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('Every income and expense, all in one place.',
            style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 17),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Search transactions',
            prefixIcon: Icon(Icons.search_rounded),
            isDense: true,
          ),
          onChanged: (value) => setState(() => _searchQuery = value),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 7,
          children: [
            for (final filter in ['all', 'income', 'expense'])
              ChoiceChip(
                label: Text(filter == 'all'
                    ? 'All'
                    : '${filter[0].toUpperCase()}${filter.substring(1)}'),
                selected: _filter == filter,
                onSelected: (_) => setState(() => _filter = filter),
              )
          ],
        ),
        const SizedBox(height: 11),
        SurfaceCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          child: filtered.isEmpty
              ? EmptyPanel(
                  icon: Icons.search_rounded,
                  title: _transactions.isEmpty
                      ? 'No transactions yet'
                      : 'No transactions found',
                  message: _transactions.isEmpty
                      ? 'Your saved transactions will appear here.'
                      : 'Try a different search or filter.',
                  action: _transactions.isEmpty ? 'Add a transaction' : null,
                  onAction: () => _openTransaction(),
                )
              : Column(
                  children: [
                    for (final item in filtered)
                      TransactionTile(
                        transaction: item,
                        onEdit: () => _openTransaction(transaction: item),
                        onDelete: () => _deleteTransaction(item),
                      )
                  ],
                ),
        )
      ],
    );
  }

  String _searchQuery = '';
  String _filter = 'all';

  Widget _walletsPage() {
    final income = _transactions
        .where((item) => item.type == 'income')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final expenses = _transactions
        .where((item) => item.type == 'expense')
        .fold<int>(0, (sum, item) => sum + item.amount);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 100),
      children: [
        const Eyebrow('YOUR ACCOUNTS, TOGETHER'),
        const SizedBox(height: 8),
        const Text('Cards & wallets',
            style: TextStyle(
                color: ink, fontSize: 25, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('Keep an eye on every place your money lives.',
            style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 16),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('COMBINED BALANCE',
                  style: TextStyle(
                      color: muted,
                      fontSize: 9,
                      letterSpacing: .9,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 5),
              Text(formatMoney(_balance),
                  style: const TextStyle(
                      color: greenDark,
                      fontSize: 26,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _summaryMini('Income tracked', income, true)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _summaryMini('Expenses tracked', expenses, false)),
                ],
              )
            ],
          ),
        ),
        const SizedBox(height: 17),
        SectionHeading('Your accounts',
            subtitle: 'Cash, cards, and savings',
            action: 'Add wallet',
            onAction: () => _openWallet()),
        const SizedBox(height: 10),
        if (_wallets.isEmpty)
          SurfaceCard(
            child: EmptyPanel(
              icon: Icons.credit_card_outlined,
              title: 'Make room for all your money',
              message: 'Create your first wallet or card to see your balance.',
              action: 'Add wallet',
              onAction: () => _openWallet(),
            ),
          )
        else
          for (final wallet in _wallets) ...[
            WalletCard(
              wallet: wallet,
              onTap: () => setState(() => _selectedWallet = wallet),
              onEdit: () => _openWallet(wallet: wallet),
              onDelete: () => _deleteWallet(wallet),
            ),
            const SizedBox(height: 13),
            Padding(
              padding: const EdgeInsets.only(left: 5, bottom: 5),
              child: Text(
                  '${wallet.name}  ·  ${wallet.type == 'cash' ? 'Cash wallet' : wallet.type} ${wallet.lastFour == null ? '' : '···· ${wallet.lastFour}'}',
                  style: const TextStyle(color: muted, fontSize: 10)),
            ),
          ],
        const SizedBox(height: 8),
        const Row(
          children: [
            Icon(Icons.verified_user_outlined, color: green, size: 15),
            SizedBox(width: 7),
            Expanded(
              child: Text(
                  'TrackFlow stores only a card label and the last four digits.',
                  style: TextStyle(color: muted, fontSize: 10)),
            ),
          ],
        )
      ],
    );
  }

  Widget _summaryMini(String label, int amount, bool isIncome) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: canvas, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: muted, fontSize: 9)),
            const SizedBox(height: 5),
            Text(formatMoney(amount),
                style: TextStyle(
                    color: isIncome ? incomeColor : expenseColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      );

  Widget _walletDetail(TrackFlowWallet wallet) {
    final items =
        _transactions.where((item) => item.walletId == wallet.id).toList();
    final income = items
        .where((item) => item.type == 'income')
        .fold<int>(0, (sum, item) => sum + item.amount);
    final expenses = items
        .where((item) => item.type == 'expense')
        .fold<int>(0, (sum, item) => sum + item.amount);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 13, 18, 100),
      children: [
        WalletCard(
          wallet: wallet,
          onEdit: () => _openWallet(wallet: wallet),
          onDelete: () => _deleteWallet(wallet),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Card information'),
              const SizedBox(height: 8),
              _detailLine('Bank', wallet.bankName),
              _detailLine(
                  'Cardholder',
                  wallet.cardholderName.isEmpty
                      ? widget.user.fullName
                      : wallet.cardholderName),
              _detailLine(
                  'Card type',
                  wallet.type == 'credit'
                      ? 'Credit'
                      : wallet.type == 'debit'
                          ? 'Debit'
                          : wallet.type),
              _detailLine(
                  'Masked number',
                  wallet.lastFour == null
                      ? 'Not provided'
                      : '••••  ${wallet.lastFour}'),
              _detailLine(
                  'Date added',
                  wallet.createdAt == null
                      ? 'Not available'
                      : formatDate(wallet.createdAt!.substring(0, 10))),
              _detailLine('Available balance', formatMoney(wallet.balance)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _summaryMini('Income', income, true)),
            const SizedBox(width: 9),
            Expanded(child: _summaryMini('Expenses', expenses, false)),
          ],
        ),
        const SizedBox(height: 20),
        SectionHeading('Wallet history',
            subtitle: 'Activity in this wallet',
            action: 'View transactions', onAction: () {
          final target = _walletHistoryKey.currentContext;
          if (target != null) {
            Scrollable.ensureVisible(
              target,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        }),
        const SizedBox(height: 9),
        SurfaceCard(
          key: _walletHistoryKey,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          child: items.isEmpty
              ? EmptyPanel(
                  icon: Icons.receipt_long_outlined,
                  title: 'Nothing here yet',
                  message: 'Transactions for this wallet will appear here.',
                  action: 'Add a transaction',
                  onAction: () => _openTransaction(wallet: wallet),
                )
              : Column(
                  children: [
                    for (final item in items)
                      TransactionTile(
                        transaction: item,
                        onEdit: () => _openTransaction(transaction: item),
                        onDelete: () => _deleteTransaction(item),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => setState(() {
            _selectedWallet = null;
            _tab = 0;
          }),
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Back to Overview'),
        )
      ],
    );
  }

  Widget _detailLine(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(
                child: Text(label,
                    style: const TextStyle(color: muted, fontSize: 11))),
            Flexible(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                      color: ink, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );

  Widget _reportsPage() {
    final today = DateTime.now();
    final defaultStart = switch (_analyticsPeriod) {
      'weekly' => DateTime(today.year, today.month, today.day)
          .subtract(const Duration(days: 6)),
      'yearly' => DateTime(today.year),
      _ => DateTime.parse('$_month-01'),
    };
    final defaultEnd = switch (_analyticsPeriod) {
      'weekly' => DateTime(today.year, today.month, today.day)
          .add(const Duration(days: 1)),
      'yearly' => DateTime(today.year + 1),
      _ => DateTime(defaultStart.year, defaultStart.month + 1),
    };
    final rangeStart = _customDateRange?.start ?? defaultStart;
    final rangeEnd = _customDateRange == null
        ? defaultEnd
        : _customDateRange!.end.add(const Duration(days: 1));
    final selectedTransactions = _transactions.where((transaction) {
      final date = DateTime.tryParse(transaction.date);
      return date != null &&
          !date.isBefore(rangeStart) &&
          date.isBefore(rangeEnd);
    }).toList();
    final monthlyIncome = selectedTransactions
        .where((item) => item.type == 'income')
        .fold<int>(0, (total, item) => total + item.amount);
    final monthlyExpenses = selectedTransactions
        .where((item) => item.type == 'expense')
        .fold<int>(0, (total, item) => total + item.amount);
    final categoryAmounts = <String, int>{};
    for (final item
        in selectedTransactions.where((item) => item.type == 'expense')) {
      categoryAmounts.update(item.category, (value) => value + item.amount,
          ifAbsent: () => item.amount);
    }
    final categories = categoryAmounts.entries
        .map((entry) => <String, dynamic>{
              'category': entry.key,
              'amount': entry.value,
            })
        .toList()
      ..sort((a, b) => (b['amount'] as int).compareTo(a['amount'] as int));
    final averageDailyExpenses = rangeEnd.difference(rangeStart).inDays <= 0
        ? monthlyExpenses
        : (monthlyExpenses / rangeEnd.difference(rangeStart).inDays).round();
    final categoryTotal = categories.fold<int>(
        0, (total, item) => total + (item['amount'] as int));
    final chartData = <Map<String, dynamic>>[];
    final daysInRange = rangeEnd.difference(rangeStart).inDays;
    final dailyBuckets = _customDateRange != null
        ? daysInRange <= 14
        : _analyticsPeriod == 'weekly';
    final monthlyBuckets =
        _customDateRange == null && _analyticsPeriod == 'yearly';
    final bucketSize = dailyBuckets
        ? 1
        : monthlyBuckets
            ? 0
            : 7;
    if (monthlyBuckets) {
      for (var month = DateTime(rangeStart.year, rangeStart.month);
          month.isBefore(rangeEnd);
          month = DateTime(month.year, month.month + 1)) {
        chartData.add(_analyticsBucket(
            month,
            DateTime(month.year, month.month + 1),
            selectedTransactions,
            _monthName(month.month).substring(0, 3)));
      }
    } else {
      var index = 0;
      for (var start = rangeStart;
          start.isBefore(rangeEnd);
          start = start.add(Duration(days: bucketSize))) {
        final end = start.add(Duration(days: bucketSize)).isAfter(rangeEnd)
            ? rangeEnd
            : start.add(Duration(days: bucketSize));
        final label = dailyBuckets
            ? const [
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
                'Sun'
              ][start.weekday - 1]
            : 'W${index + 1}';
        chartData
            .add(_analyticsBucket(start, end, selectedTransactions, label));
        index++;
      }
    }
    final maxValue = chartData.fold<int>(1, (maximum, item) {
      final income = item['income'] as int;
      final expenses = item['expenses'] as int;
      final balance = income - expenses;
      return [maximum, income, expenses, balance.abs()]
          .reduce((a, b) => a > b ? a : b);
    });
    final selectedDate = DateTime.parse('$_month-01');
    final colors = [
      green,
      const Color(0xFF6698C1),
      const Color(0xFFE1A666),
      const Color(0xFF9889C4),
      const Color(0xFFD87D85),
      const Color(0xFF76A88D),
      const Color(0xFF94A2AD),
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 100),
      children: [
        const Eyebrow('YOUR MONEY, AT A GLANCE'),
        const SizedBox(height: 8),
        const Text('Reports & insights',
            style: TextStyle(
                color: ink, fontSize: 25, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('Small patterns can lead to big-picture clarity.',
            style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 13),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'weekly', label: Text('Weekly')),
            ButtonSegment(value: 'monthly', label: Text('Monthly')),
            ButtonSegment(value: 'yearly', label: Text('Yearly')),
          ],
          selected: {_analyticsPeriod},
          onSelectionChanged: (selected) => setState(() {
            _analyticsPeriod = selected.first;
            _customDateRange = null;
          }),
        ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () async {
            final picked = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
              initialDateRange: _customDateRange ??
                  DateTimeRange(start: defaultStart, end: today),
            );
            if (picked != null) {
              setState(() {
                _customDateRange = picked;
                _analyticsPeriod = 'monthly';
              });
            }
          },
          icon: const Icon(Icons.date_range_outlined, size: 18),
          label: Text(_customDateRange == null
              ? 'Select date range'
              : '${formatDate(localIsoDate(_customDateRange!.start))} – ${formatDate(localIsoDate(_customDateRange!.end))}'),
        ),
        const SizedBox(height: 9),
        if (_analyticsPeriod == 'monthly' && _customDateRange == null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left)),
              Text(
                '${_monthName(selectedDate.month)} ${selectedDate.year}',
                style: const TextStyle(
                    color: ink, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              IconButton(
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right)),
            ],
          ),
        Row(
          children: [
            Expanded(child: _reportStat('Income', monthlyIncome, incomeColor)),
            const SizedBox(width: 8),
            Expanded(
                child: _reportStat('Expenses', monthlyExpenses, expenseColor)),
          ],
        ),
        const SizedBox(height: 9),
        _reportStat('Remaining balance', monthlyIncome - monthlyExpenses, ink),
        const SizedBox(height: 12),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeading('Financial summary',
                  subtitle: _customDateRange == null
                      ? 'Selected $_analyticsPeriod period'
                      : 'Selected custom date range'),
              const SizedBox(height: 10),
              _detailLine(
                  'Net savings', formatMoney(monthlyIncome - monthlyExpenses)),
              _detailLine(
                  'Highest expense category',
                  categories.isEmpty
                      ? 'No expenses'
                      : categories.first['category'] as String),
              _detailLine(
                  'Lowest expense category',
                  categories.isEmpty
                      ? 'No expenses'
                      : categories.last['category'] as String),
              _detailLine(
                  'Average daily expenses', formatMoney(averageDailyExpenses)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeading('Income & expenses',
                  subtitle: 'Real transactions · selected period'),
              const SizedBox(height: 17),
              if (selectedTransactions.isEmpty)
                const EmptyPanel(
                  icon: Icons.bar_chart_rounded,
                  title: 'Your chart is waiting',
                  message:
                      'Income and expense comparisons appear when you add transactions.',
                )
              else
                SizedBox(
                  height: 155,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final item in chartData) _periodBars(item, maxValue),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              const Wrap(
                spacing: 15,
                children: [
                  _Legend(color: green, label: 'Income'),
                  _Legend(color: Color(0xFFE4B27D), label: 'Expenses'),
                  _Legend(color: Color(0xFF6698C1), label: 'Remaining'),
                ],
              )
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeading('Spending breakdown',
                  subtitle: _customDateRange == null
                      ? 'By category · selected $_analyticsPeriod period'
                      : 'By category · selected date range'),
              const SizedBox(height: 15),
              if (categories.isEmpty)
                const EmptyPanel(
                  icon: Icons.pie_chart_outline,
                  title: 'No expenses yet',
                  message:
                      'Your spending categories show up as you log expenses.',
                )
              else ...[
                ExpenseDonutChart(
                  slices: [
                    for (var index = 0; index < categories.length; index++)
                      DonutSlice(
                        label: categories[index]['category'] as String,
                        amount: categories[index]['amount'] as int,
                        color: colors[index % colors.length],
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                for (var index = 0; index < categories.length; index++)
                  _categoryRow(
                    categories[index],
                    categoryTotal,
                    colors[index % colors.length],
                  )
              ]
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeading('Selected period',
                  subtitle:
                      '${formatDate(localIsoDate(rangeStart))} – ${formatDate(localIsoDate(rangeEnd.subtract(const Duration(days: 1))))}'),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _summaryMini('Income', monthlyIncome, true)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _summaryMini('Expenses', monthlyExpenses, false)),
                ],
              )
            ],
          ),
        )
      ],
    );
  }

  Widget _reportStat(String label, int value, Color color) => SurfaceCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(),
                style: const TextStyle(
                    color: muted,
                    fontSize: 9,
                    letterSpacing: .5,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(formatMoney(value),
                  style: TextStyle(
                      color: color, fontSize: 18, fontWeight: FontWeight.w800)),
            )
          ],
        ),
      );

  Map<String, dynamic> _analyticsBucket(
    DateTime start,
    DateTime end,
    List<TrackFlowTransaction> transactions,
    String label,
  ) {
    final selected = transactions.where((transaction) {
      final date = DateTime.parse(transaction.date);
      return !date.isBefore(start) && date.isBefore(end);
    });
    return {
      'label': label,
      'income': selected
          .where((transaction) => transaction.type == 'income')
          .fold<int>(0, (total, transaction) => total + transaction.amount),
      'expenses': selected
          .where((transaction) => transaction.type == 'expense')
          .fold<int>(0, (total, transaction) => total + transaction.amount),
    };
  }

  Widget _periodBars(Map<String, dynamic> data, int maxValue) {
    final income = data['income'] as int;
    final expenses = data['expenses'] as int;
    final balance = income - expenses;
    final maximumHeight = 112.0;
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Tooltip(
                  message: 'Income: ${formatMoney(income)}',
                  child: _bar(income, maxValue, maximumHeight, green),
                ),
                const SizedBox(width: 2),
                Tooltip(
                  message: 'Expenses: ${formatMoney(expenses)}',
                  child: _bar(expenses, maxValue, maximumHeight,
                      const Color(0xFFE4B27D)),
                ),
                const SizedBox(width: 2),
                Tooltip(
                  message: 'Remaining: ${formatMoney(balance)}',
                  child: _bar(balance.abs(), maxValue, maximumHeight,
                      const Color(0xFF6698C1)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Text(data['label'] as String,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: const TextStyle(color: muted, fontSize: 8)),
        ],
      ),
    );
  }

  Widget _bar(int value, int max, double maximumHeight, Color color) =>
      Container(
        width: 6,
        height: value == 0
            ? 3
            : (value / max * maximumHeight).clamp(4, maximumHeight).toDouble(),
        decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
      );

  Widget _categoryRow(Map<String, dynamic> data, int total, Color color) {
    final amount = (data['amount'] as num).toInt();
    final percentage = total == 0 ? 0 : (amount * 100 / total).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(data['category'] as String,
                      style: const TextStyle(color: muted, fontSize: 11))),
              Text(formatMoney(amount),
                  style: const TextStyle(
                      color: ink, fontSize: 11, fontWeight: FontWeight.w700)),
              const SizedBox(width: 7),
              Text('$percentage%',
                  style: const TextStyle(color: muted, fontSize: 10)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (amount / total).clamp(0, 1).toDouble(),
              minHeight: 5,
              color: color,
              backgroundColor: const Color(0xFFF0F3F0),
            ),
          )
        ],
      ),
    );
  }

  String _monthName(int month) => const [
        '',
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December'
      ][month];
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: muted, fontSize: 10)),
        ],
      );
}

class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({
    super.key,
    required this.wallets,
    this.initial,
    this.defaultType,
    this.defaultWallet,
  });

  final List<TrackFlowWallet> wallets;
  final TrackFlowTransaction? initial;
  final String? defaultType;
  final TrackFlowWallet? defaultWallet;

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _description;
  late String _type;
  late String _date;
  late String _category;
  late int _walletId;

  static const _incomeCategories = [
    'Salary',
    'Allowance',
    'Business',
    'Other Income'
  ];
  static const _expenseCategories = [
    'Food',
    'Transportation',
    'Shopping',
    'Bills',
    'Education',
    'Entertainment',
    'Other Expenses'
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _type = initial?.type ?? widget.defaultType ?? 'expense';
    _amount = TextEditingController(
        text: initial == null ? '' : (initial.amount / 100).toStringAsFixed(2));
    _description = TextEditingController(text: initial?.description ?? '');
    _date = initial?.date ?? localIsoDate(DateTime.now());
    _category = initial?.category ??
        (_type == 'income'
            ? _incomeCategories.first
            : _expenseCategories.first);
    _walletId = initial?.walletId ??
        widget.defaultWallet?.id ??
        widget.wallets.first.id;
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final current = DateTime.tryParse(_date) ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (date != null) setState(() => _date = localIsoDate(date));
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) return;
    Navigator.pop(context, <String, dynamic>{
      'type': _type,
      'amount': amount,
      'category': _category,
      'description': _description.text.trim(),
      'date': _date,
      'walletId': _walletId,
    });
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        _type == 'income' ? _incomeCategories : _expenseCategories;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 18 + bottom),
      child: Form(
        key: _key,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                      color: line, borderRadius: BorderRadius.circular(5)),
                ),
              ),
              const SizedBox(height: 17),
              Text(
                  widget.initial == null
                      ? 'Add a transaction'
                      : 'Edit transaction',
                  style: const TextStyle(
                      color: ink, fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              const Text('Capture it now. Thank yourself later.',
                  style: TextStyle(color: muted, fontSize: 11)),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: 'expense',
                      label: Text('Expense'),
                      icon: Icon(Icons.north_east_rounded)),
                  ButtonSegment(
                      value: 'income',
                      label: Text('Income'),
                      icon: Icon(Icons.south_west_rounded)),
                ],
                selected: {_type},
                onSelectionChanged: (selected) => setState(() {
                  _type = selected.first;
                  _category = _type == 'income'
                      ? _incomeCategories.first
                      : _expenseCategories.first;
                }),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))
                ],
                decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixText: '\$ ',
                    prefixIcon: Icon(Icons.attach_money_rounded)),
                validator: (value) {
                  final amount = double.tryParse(value ?? '');
                  return amount == null || amount <= 0
                      ? 'Enter an amount greater than zero.'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey(_type),
                initialValue: _category,
                decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category_outlined)),
                items: categories
                    .map((category) => DropdownMenuItem(
                        value: category, child: Text(category)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 120,
                decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'What was it for?',
                    prefixIcon: Icon(Icons.notes_rounded),
                    counterText: ''),
                validator: (value) => value == null || value.trim().length < 2
                    ? 'Enter at least 2 characters.'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _walletId,
                decoration: const InputDecoration(
                    labelText: 'Wallet',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined)),
                items: widget.wallets
                    .map((wallet) => DropdownMenuItem(
                          value: wallet.id,
                          child: Text(
                              '${wallet.name} · ${formatMoney(wallet.balance)}',
                              overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _walletId = value);
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Text('Date · ${formatDate(_date)}'),
              ),
              const SizedBox(height: 15),
              FilledButton(
                onPressed: _save,
                child: Text(widget.initial == null
                    ? 'Save transaction'
                    : 'Save changes'),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class WalletFormSheet extends StatefulWidget {
  const WalletFormSheet({
    super.key,
    required this.api,
    this.wallet,
    this.initialType,
  });

  final TrackFlowApi api;
  final TrackFlowWallet? wallet;
  final String? initialType;

  @override
  State<WalletFormSheet> createState() => _WalletFormSheetState();
}

class _WalletFormSheetState extends State<WalletFormSheet> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _balance;
  late final TextEditingController _lastFour;
  late final TextEditingController _bankName;
  late final TextEditingController _cardholderName;
  late String _type;
  String _cardColor = '#347F71';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final wallet = widget.wallet;
    _name = TextEditingController(text: wallet?.name ?? '');
    _balance = TextEditingController(
        text: wallet == null
            ? '0.00'
            : (wallet.initialBalance / 100).toStringAsFixed(2));
    _lastFour = TextEditingController(text: wallet?.lastFour ?? '');
    _bankName = TextEditingController(text: wallet?.bankName ?? '');
    _cardholderName = TextEditingController(text: wallet?.cardholderName ?? '');
    _type = wallet?.type ?? widget.initialType ?? 'cash';
    _cardColor = wallet?.cardColor ?? '#347F71';
  }

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    _lastFour.dispose();
    _bankName.dispose();
    _cardholderName.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final balance = double.parse(_balance.text);
      await widget.api.saveWallet(
        {
          'name': _name.text.trim(),
          'bankName': _bankName.text.trim().isEmpty
              ? _name.text.trim()
              : _bankName.text.trim(),
          'cardholderName': _cardholderName.text.trim(),
          'cardColor': _cardColor,
          'type': _type,
          'initialBalance': balance,
          'lastFour': _lastFour.text.isEmpty ? null : _lastFour.text,
        },
        id: widget.wallet?.id,
      );
      if (mounted) Navigator.pop(context, true);
    } on TrackFlowApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = _type == 'debit' || _type == 'credit';
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 18 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _key,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                      color: line, borderRadius: BorderRadius.circular(5)),
                ),
              ),
              const SizedBox(height: 17),
              Text(widget.wallet == null ? 'Add a wallet' : 'Edit wallet',
                  style: const TextStyle(
                      color: ink, fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              const Text('Cash, cards, savings — make it yours.',
                  style: TextStyle(color: muted, fontSize: 11)),
              const SizedBox(height: 17),
              TextFormField(
                controller: _name,
                maxLength: 40,
                decoration: const InputDecoration(
                    labelText: 'Wallet name',
                    hintText: 'e.g. Everyday card',
                    prefixIcon: Icon(Icons.drive_file_rename_outline),
                    counterText: ''),
                validator: (value) => value == null || value.trim().length < 2
                    ? 'Enter at least 2 characters.'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                    labelText: 'Wallet type',
                    prefixIcon: Icon(Icons.credit_card_outlined)),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'debit', child: Text('Debit card')),
                  DropdownMenuItem(value: 'credit', child: Text('Credit card')),
                  DropdownMenuItem(value: 'savings', child: Text('Savings')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              if (card) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bankName,
                  maxLength: 50,
                  decoration: const InputDecoration(
                    labelText: 'Bank name',
                    prefixIcon: Icon(Icons.account_balance_outlined),
                    counterText: '',
                  ),
                  validator: (value) => value != null && value.length > 50
                      ? 'Bank name must be 50 characters or fewer.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cardholderName,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Cardholder name',
                    prefixIcon: Icon(Icons.person_outline),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Card color',
                    style: TextStyle(color: muted, fontSize: 12)),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 10,
                  children: [
                    for (final color in [
                      '#347F71',
                      '#55798A',
                      '#737D9A',
                      '#9B6F90',
                      '#B47B50',
                    ])
                      InkWell(
                        onTap: () => setState(() => _cardColor = color),
                        customBorder: const CircleBorder(),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Color(0xFF000000 |
                              int.parse(color.substring(1), radix: 16)),
                          child: _cardColor == color
                              ? const Icon(Icons.check,
                                  color: Colors.white, size: 15)
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _balance,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                decoration: const InputDecoration(
                    labelText: 'Starting balance',
                    prefixText: '\$ ',
                    prefixIcon: Icon(Icons.account_balance_outlined)),
                validator: (value) {
                  final amount = double.tryParse(value ?? '');
                  return amount == null
                      ? 'Enter a valid balance.'
                      : amount.abs() > 1000000000
                          ? 'Balance is too large.'
                          : null;
                },
              ),
              if (card) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _lastFour,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  decoration: const InputDecoration(
                      labelText: 'Last four digits (optional)',
                      prefixIcon: Icon(Icons.password_outlined),
                      counterText: ''),
                  validator: (value) =>
                      value != null && value.isNotEmpty && value.length != 4
                          ? 'Enter four digits or leave blank.'
                          : null,
                ),
                const SizedBox(height: 5),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!,
                    style: const TextStyle(color: expenseColor, fontSize: 12)),
              ],
              const SizedBox(height: 15),
              FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy
                      ? 'Saving…'
                      : widget.wallet == null
                          ? 'Add wallet'
                          : 'Save changes')),
              const SizedBox(height: 8),
              const Text(
                'For your safety, never enter a full card number.',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
