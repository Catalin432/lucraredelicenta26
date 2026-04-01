import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'models/user_profile.dart';
import 'models/nutrition_plan.dart';
import 'network/backend_client.dart';
import 'storage/app_storage.dart';
import 'theme/app_theme.dart';

class AuthFlow extends StatefulWidget {
  final BackendClient backend;
  final Widget Function(
    NutritionPlan plan,
    UserProfile? profile,
    Map<String, String> answers,
    AppState? overrideState,
  ) onFinished;

  const AuthFlow({
    super.key,
    required this.backend,
    required this.onFinished,
  });

  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  bool _isLogin = true;
  bool _showQuestions = false;
  bool _isBusy = false;

  UserProfile? _pendingProfile;

  final _usernameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: _showQuestions
                ? QuestionnaireScreen(
                    key: const ValueKey('questions'),
                    displayName: _displayNameFromProfile(_pendingProfile),
                    onFinish: (result) => _goHome(context, result),
                    onBackToAuth: () => setState(() => _showQuestions = false),
                  )
                : _buildAuthScreen(),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthScreen() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 36, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const _AuthHero(),
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.xLarge),
                  border: Border.all(color: AppColors.divider),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(AppRadii.large),
                      ),
                      child: Row(
                        children: [
                          _SegmentButton(
                            label: 'Login',
                            active: _isLogin,
                            onTap: () => setState(() => _isLogin = true),
                          ),
                          const SizedBox(width: 8),
                          _SegmentButton(
                            label: 'Sign up',
                            active: !_isLogin,
                            onTap: () => setState(() => _isLogin = false),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _isLogin ? 'Login' : 'Sign up',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (!_isLogin) ...[
                      _InputField(
                        label: 'Username',
                        hint: 'e.g., alex_01',
                        controller: _usernameController,
                        keyboardType: TextInputType.text,
                        icon: Icons.alternate_email_rounded,
                      ),
                      const SizedBox(height: 14),
                      _InputField(
                        label: 'First name',
                        hint: 'e.g., Alex',
                        controller: _firstNameController,
                        keyboardType: TextInputType.name,
                        icon: Icons.badge_rounded,
                      ),
                      const SizedBox(height: 14),
                      _InputField(
                        label: 'Last name',
                        hint: 'e.g., Ionescu',
                        controller: _lastNameController,
                        keyboardType: TextInputType.name,
                        icon: Icons.person_outline_rounded,
                      ),
                      const SizedBox(height: 14),
                    ],
                    _InputField(
                      label: 'Email',
                      hint: 'alex@email.com',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      icon: Icons.mail_outline_rounded,
                    ),
                    const SizedBox(height: 14),
                    _InputField(
                      label: 'Password',
                      hint: '********',
                      controller: _passwordController,
                      obscureText: true,
                      icon: Icons.lock_outline_rounded,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentBlue,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(56),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadii.medium),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                          shadowColor: AppColors.accentBlue.withOpacity(0.28),
                          elevation: 0,
                        ),
                        onPressed: _isBusy ? null : _continueToQuestions,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_isLogin ? 'Continue' : 'Create account'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _isBusy
                          ? null
                          : () => _continueToQuestions(asGuest: true),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.secondary,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.divider),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Continue as guest',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _continueToQuestions({bool asGuest = false}) {
    if (asGuest) {
      _handleGuest();
      return;
    }
    if (_isLogin) {
      _handleLogin();
      return;
    }
    _handleSignup();
  }

  void _goHome(BuildContext context, QuestionnaireResult result) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => widget.onFinished(
          result.plan,
          _pendingProfile,
          result.answers,
          null,
        ),
      ),
    );
  }

  void _goHomeWithState(AppState state) {
    final plan = state.plan;
    if (plan == null) {
      _showError('No saved plan. Complete the questionnaire.');
      if (mounted) {
        setState(() {
          _showQuestions = true;
        });
      }
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => widget.onFinished(
          plan,
          state.profile,
          state.questionnaireAnswers,
          state,
        ),
      ),
    );
  }

  Future<void> _handleGuest() async {
    setState(() {
      _isBusy = true;
    });
    try {
      await widget.backend.clearSession();
      _pendingProfile = _buildProfile(isGuest: true);
      setState(() {
        _showQuestions = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _handleSignup() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showError('Enter email and password.');
      return;
    }
    setState(() {
      _isBusy = true;
    });
    try {
      await widget.backend.register(
        email: email,
        password: password,
        username: _usernameController.text.trim().isEmpty
            ? null
            : _usernameController.text.trim(),
        firstName: _firstNameController.text.trim().isEmpty
            ? null
            : _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim().isEmpty
            ? null
            : _lastNameController.text.trim(),
      );
      _pendingProfile = _buildProfile(isGuest: false);
      if (mounted) {
        setState(() {
          _showQuestions = true;
        });
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showError('Enter email and password.');
      return;
    }
    setState(() {
      _isBusy = true;
    });
    try {
      await widget.backend.login(email: email, password: password);
      final remoteState = await widget.backend.fetchState();
      if (remoteState != null && remoteState.plan != null) {
        _goHomeWithState(remoteState);
      } else {
        _showError(
          'Acest cont nu are inca un plan salvat. Completeaza intrebarile doar la inregistrare.',
        );
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  UserProfile _buildProfile({required bool isGuest}) {
    final username = _usernameController.text.trim();
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    return UserProfile(
      username: username.isEmpty ? null : username,
      firstName: firstName.isEmpty ? null : firstName,
      lastName: lastName.isEmpty ? null : lastName,
      email: email.isEmpty ? null : email,
      passwordHash: _hashPassword(password),
      isGuest: isGuest,
      createdAt: DateTime.now(),
    );
  }

  String _displayNameFromProfile(UserProfile? profile) {
    if (profile == null) {
      return '';
    }
    final first = profile.firstName ?? '';
    final last = profile.lastName ?? '';
    final combined = [first, last].where((part) => part.isNotEmpty).join(' ');
    if (combined.isNotEmpty) {
      return combined;
    }
    return profile.username ?? '';
  }

  String? _hashPassword(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final bytes = utf8.encode(trimmed);
    return sha256.convert(bytes).toString();
  }

  void _showError(String message) {
    final text = message.replaceFirst('Exception: ', '').trim();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text.isEmpty ? 'Unknown error.' : text)),
    );
  }
}

class QuestionnaireResult {
  final NutritionPlan plan;
  final Map<String, String> answers;

  const QuestionnaireResult({
    required this.plan,
    required this.answers,
  });
}

class QuestionnaireScreen extends StatefulWidget {
  final ValueChanged<QuestionnaireResult> onFinish;
  final VoidCallback? onBackToAuth;
  final String? displayName;

  const QuestionnaireScreen({
    super.key,
    required this.onFinish,
    this.onBackToAuth,
    this.displayName,
  });

  @override
  State<QuestionnaireScreen> createState() => _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends State<QuestionnaireScreen> {
  final Map<String, String> _answers = {};
  final Map<String, FixedExtentScrollController> _pickerControllers = {};
  int _current = 0;

  static const _questions = [
    _Question(
      id: 'sex',
      title: '👋 Which sex describes you?',
      subtitle: 'Used to personalize calorie calculations.',
      options: [
        _Option(value: 'female', title: 'Female 👩'),
        _Option(value: 'male', title: 'Male 👨'),
        _Option(value: 'other', title: 'Other 🌈'),
      ],
    ),
    _Question(
      id: 'activity',
      title: '🏃 How active are you?',
      subtitle: 'Activity level adjusts daily calories.',
      options: [
        _Option(
          value: '1.2',
          title: 'Lightly active 🙂',
          subtitle: 'Occasional walks, desk job',
        ),
        _Option(
          value: '1.375',
          title: 'Moderately active 🙂',
          subtitle: 'Activity 2-3 times per week',
        ),
        _Option(
          value: '1.55',
          title: 'Active 💪',
          subtitle: 'Regular training 3-5 days',
        ),
        _Option(
          value: '1.725',
          title: 'Very active 🔥',
          subtitle: 'Intense training almost daily',
        ),
      ],
    ),
    _Question(
      id: 'age',
      title: '🎯 How old are you?',
      subtitle: 'Used to personalize your plan.',
      options: [
        _Option(value: '17', title: 'Under 18 🧒'),
        _Option(value: '22', title: '18-25 🙂'),
        _Option(value: '30', title: '26-35 🙂'),
        _Option(value: '42', title: '36-50 🙂'),
        _Option(value: '55', title: '50+ 🌟'),
      ],
    ),
    _Question(
      id: 'height',
      title: '📏 Your height',
      subtitle: 'Select your height in cm.',
      input: _QuestionInput(
        min: 140,
        max: 210,
        initial: 175,
        step: 1,
        unit: 'cm',
      ),
    ),
    _Question(
      id: 'weight',
      title: '⚖️ Current weight',
      subtitle: 'Select your weight in kg.',
      input: _QuestionInput(
        min: 40,
        max: 140,
        initial: 75,
        step: 1,
        unit: 'kg',
      ),
    ),
    _Question(
      id: 'target_weight',
      title: '🎯 Target weight',
      subtitle: 'Set your goal weight in kg.',
      input: _QuestionInput(
        min: 40,
        max: 140,
        initial: 70,
        step: 1,
        unit: 'kg',
      ),
    ),
    _Question(
      id: 'goal',
      title: '🚀 Your goal',
      subtitle: 'We set the plan direction.',
      options: [
        _Option(value: 'lose', title: 'Lose weight 🎯'),
        _Option(value: 'maintain', title: 'Maintain ⚖️'),
        _Option(value: 'gain', title: 'Build muscle 💪'),
      ],
    ),
    _Question(
      id: 'pace',
      title: '⏱️ Preferred pace',
      subtitle: 'We adjust calories based on pace.',
      options: [
        _Option(value: 'slow', title: 'Slow and steady 🐢'),
        _Option(value: 'balanced', title: 'Balanced ⚖️'),
        _Option(value: 'fast', title: 'Fast (tracked) ⚡'),
      ],
    ),
    _Question(
      id: 'strength',
      title: '🏋️ How often do you strength train?',
      subtitle: 'Helps set protein targets.',
      options: [
        _Option(value: '1.4', title: 'Rarely or never 🙂'),
        _Option(value: '1.7', title: '2-3 times per week 💪'),
        _Option(value: '2.0', title: '4+ times per week 🔥'),
      ],
    ),
  ];

  @override
  void dispose() {
    for (final controller in _pickerControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final question = _questions[_current];
    final progress = (_current + 1) / _questions.length;

    if (question.input != null) {
      _answers.putIfAbsent(
        question.id,
        () => question.input!.initial.round().toString(),
      );
    }

    final hasAnswer = _hasAnswer(question);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: _current == 0
                        ? (widget.onBackToAuth ?? Navigator.of(context).pop)
                        : _prev,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: AppColors.divider,
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_current + 1}/${_questions.length}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                question.title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                question.subtitle,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final maxWidth = constraints.maxWidth < 440
                        ? constraints.maxWidth
                        : 440.0;
                    return Center(
                      child: SizedBox(
                        width: maxWidth,
                        child: question.input != null
                            ? _PickerInputCard(
                                values: _pickerValues(question.input!),
                                unit: question.input!.unit,
                                controller: _pickerController(
                                  question.id,
                                  question.input!,
                                ),
                                onChanged: (value) => _select(
                                  question.id,
                                  value.toString(),
                                ),
                              )
                            : SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (var i = 0;
                                        i < question.options.length;
                                        i++) ...[
                                      _ChoiceTile(
                                        title: question.options[i].title,
                                        subtitle: question.options[i].subtitle,
                                        selected: _answers[question.id] ==
                                            question.options[i].value,
                                        onTap: () => _select(
                                          question.id,
                                          question.options[i].value,
                                        ),
                                      ),
                                      if (i != question.options.length - 1)
                                        const SizedBox(height: 12),
                                    ],
                                  ],
                                ),
                              ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.divider,
                        disabledForegroundColor: AppColors.muted,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      onPressed: hasAnswer ? _next : null,
                      child: Text(
                        _current == _questions.length - 1 ? 'Finish' : 'Next',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _select(String questionId, String optionValue) {
    setState(() {
      _answers[questionId] = optionValue;
    });
  }

  FixedExtentScrollController _pickerController(
    String questionId,
    _QuestionInput input,
  ) {
    final values = _pickerValues(input);
    final selected = _answers[questionId];
    final selectedValue = int.tryParse(selected ?? '') ?? input.initial.round();
    final index = values.indexOf(selectedValue).clamp(0, values.length - 1);

    return _pickerControllers.putIfAbsent(
      questionId,
      () => FixedExtentScrollController(initialItem: index),
    );
  }

  List<int> _pickerValues(_QuestionInput input) {
    final values = <int>[];
    for (var v = input.min; v <= input.max; v += input.step) {
      values.add(v);
    }
    return values;
  }

  bool _hasAnswer(_Question question) {
    if (question.input != null) {
      return true;
    }
    final value = _answers[question.id];
    return value != null && value.isNotEmpty;
  }

  void _prev() {
    if (_current > 0) {
      setState(() {
        _current -= 1;
      });
    }
  }

  void _next() {
    if (_current < _questions.length - 1) {
      setState(() {
        _current += 1;
      });
      return;
    }
    widget.onFinish(
      QuestionnaireResult(
        plan: _buildPlan(),
        answers: Map<String, String>.from(_answers),
      ),
    );
  }

  NutritionPlan _buildPlan() {
    final sex = _answers['sex'] ?? 'other';
    final age = _parseDouble('age', 30);
    final height = _parseDouble('height', 175);
    final weight = _parseDouble('weight', 75);
    final targetWeight = _parseDouble('target_weight', weight);
    final activity = _parseDouble('activity', 1.2);
    final strength = _parseDouble('strength', 1.6);
    final goal = _answers['goal'] ?? 'maintain';
    final pace = _answers['pace'] ?? 'balanced';
    final derivedGoal = _derivedGoal(goal, weight, targetWeight);

    final sexOffset = _sexOffset(sex);
    final bmr = 10 * weight + 6.25 * height - 5 * age + sexOffset;
    final tdee = bmr * activity;

    final goalDelta = _goalDelta(derivedGoal);
    final paceDelta = _paceDelta(derivedGoal, pace);
    final caloriesRaw = (tdee + goalDelta + paceDelta).round();
    final caloriesGoal = caloriesRaw.clamp(1200, 4000).toInt();

    var proteinFactor = strength;
    if (derivedGoal == 'lose') {
      proteinFactor += 0.2;
    } else if (derivedGoal == 'gain') {
      proteinFactor += 0.1;
    }
    if (proteinFactor > 2.2) {
      proteinFactor = 2.2;
    }

    final protein = (weight * proteinFactor).round();
    final fats = ((caloriesGoal * 0.25) / 9).round();
    var carbs = ((caloriesGoal - protein * 4 - fats * 9) / 4).round();
    if (carbs < 0) {
      carbs = 0;
    }

    final name = (widget.displayName ?? '').trim();

    return NutritionPlan(
      caloriesGoal: caloriesGoal,
      proteinGrams: protein,
      carbsGrams: carbs,
      fatsGrams: fats,
      displayName: name.isEmpty ? 'User' : name,
      sex: sex,
      age: age.round(),
      heightCm: height.round(),
      weightKg: weight.round(),
      targetWeightKg: targetWeight.round(),
      goal: derivedGoal,
      activityLevel: activity,
    );
  }

  double _parseDouble(String key, double fallback) {
    final value = _answers[key];
    if (value == null) {
      return fallback;
    }
    return double.tryParse(value) ?? fallback;
  }

  double _sexOffset(String value) {
    switch (value) {
      case 'male':
        return 5;
      case 'female':
        return -161;
      default:
        return -78;
    }
  }

  String _derivedGoal(String goal, double weight, double targetWeight) {
    if (targetWeight < weight - 1) {
      return 'lose';
    }
    if (targetWeight > weight + 1) {
      return 'gain';
    }
    return goal;
  }

  int _goalDelta(String goal) {
    switch (goal) {
      case 'lose':
        return -350;
      case 'gain':
        return 250;
      default:
        return 0;
    }
  }

  int _paceDelta(String goal, String pace) {
    if (goal == 'maintain') {
      return 0;
    }
    switch (pace) {
      case 'slow':
        return goal == 'gain' ? 150 : -200;
      case 'fast':
        return goal == 'gain' ? 350 : -450;
      default:
        return 0;
    }
  }
}

class _Question {
  final String id;
  final String title;
  final String subtitle;
  final List<_Option> options;
  final _QuestionInput? input;

  const _Question({
    required this.id,
    required this.title,
    required this.subtitle,
    this.options = const [],
    this.input,
  });
}

class _QuestionInput {
  final int min;
  final int max;
  final int initial;
  final int step;
  final String unit;

  const _QuestionInput({
    required this.min,
    required this.max,
    required this.initial,
    required this.step,
    required this.unit,
  });
}

class _Option {
  final String value;
  final String title;
  final String? subtitle;

  const _Option({
    required this.value,
    required this.title,
    this.subtitle,
  });
}

class _LogoMark extends StatelessWidget {
  const _LogoMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppShadows.card,
      ),
      child: const Icon(
        Icons.local_fire_department_rounded,
        color: Colors.white,
        size: 38,
      ),
    );
  }
}

class _AuthHero extends StatelessWidget {
  const _AuthHero();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _LogoMark(),
        SizedBox(height: 18),
        Text(
          'NutriTrack',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppColors.secondary,
            letterSpacing: -0.6,
          ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: active ? AppColors.secondary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.medium),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : AppColors.muted,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final IconData icon;

  const _InputField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(
              icon,
              color: AppColors.muted,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = selected ? Colors.white : AppColors.primary;
    final subtitleColor = selected ? Colors.white70 : AppColors.muted;

    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: subtitleColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerInputCard extends StatelessWidget {
  final List<int> values;
  final String unit;
  final FixedExtentScrollController controller;
  final ValueChanged<int> onChanged;

  const _PickerInputCard({
    required this.values,
    required this.unit,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SizedBox(
        height: 210,
        child: CupertinoPicker(
          scrollController: controller,
          itemExtent: 40,
          diameterRatio: 2.2,
          squeeze: 1.1,
          useMagnifier: true,
          magnification: 1.06,
          selectionOverlay: Container(
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.divider.withOpacity(0.35),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onSelectedItemChanged: (index) => onChanged(values[index]),
          children: [
            for (final value in values)
              Center(
                child: Text(
                  '$value $unit',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
