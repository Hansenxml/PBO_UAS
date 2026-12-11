import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/quiz_attempt.dart';
import '../../models/quiz_question.dart';
import '../../services/quiz_service.dart';
import 'result_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.userId,
    required this.session,
  });

  final int userId;
  final QuizSession session;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final QuizService _quizService = QuizService();
  bool _submitting = false;

  QuizSession get _session => widget.session;

  Future<bool> _confirmExit() async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Keluar dari kuis?'),
        content: const Text('Jawaban pada sesi ini belum disimpan.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Lanjutkan')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar')),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _nextOrFinish() async {
    if (_session.currentSelection == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih satu jawaban terlebih dahulu.')));
      return;
    }
    if (!_session.isLast) {
      setState(() => _session.next());
      return;
    }

    setState(() => _submitting = true);
    try {
      final QuizAttempt attempt = await _quizService.finishSession(
        userId: widget.userId,
        session: _session,
      );
      if (!mounted) return;
      final QuizAttempt? result = await Navigator.of(context).push<QuizAttempt>(
        MaterialPageRoute<QuizAttempt>(
          builder: (_) => ResultScreen(attempt: attempt, session: _session),
        ),
      );
      if (result != null && mounted) Navigator.of(context).pop(result);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal menyimpan hasil kuis.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final QuizQuestion question = _session.currentQuestion;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) return;
        final bool exit = await _confirmExit();
        if (exit && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Soal ${_session.currentIndex + 1} dari ${_session.totalQuestions}'),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () async {
              final bool exit = await _confirmExit();
              if (exit && mounted) Navigator.of(context).pop();
            },
          ),
        ),
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: _session.progress,
                    minHeight: 10,
                    backgroundColor: AppTheme.primary.withValues(alpha: 0.10),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          Chip(avatar: const Icon(Icons.category_outlined, size: 18), label: Text(question.category)),
                          Chip(avatar: const Icon(Icons.signal_cellular_alt_rounded, size: 18), label: Text(question.difficulty)),
                          Chip(avatar: const Icon(Icons.tune_rounded, size: 18), label: Text(question.typeLabel)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            question.text,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  height: 1.4,
                                ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      ...List<Widget>.generate(question.options.length, (int index) {
                        final bool selected = _session.currentSelection == index;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: _submitting
                                ? null
                                : () {
                                    setState(() => _session.answer(index));
                                  },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: selected ? AppTheme.primary.withValues(alpha: 0.10) : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: selected ? AppTheme.primary : const Color(0xFFE5E7EB),
                                  width: selected ? 1.8 : 1,
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: selected ? AppTheme.primary : const Color(0xFFF1F3F8),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      String.fromCharCode(65 + index),
                                      style: TextStyle(
                                        color: selected ? Colors.white : AppTheme.textPrimary,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(question.options[index], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                  ),
                                  Icon(
                                    selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                    color: selected ? AppTheme.primary : AppTheme.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFEDEFF5))),
                ),
                child: Row(
                  children: <Widget>[
                    if (!_session.isFirst)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _submitting ? null : () => setState(() => _session.previous()),
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: const Text('Sebelumnya'),
                        ),
                      ),
                    if (!_session.isFirst) const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _submitting ? null : _nextOrFinish,
                        icon: _submitting
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                            : Icon(_session.isLast ? Icons.flag_rounded : Icons.arrow_forward_rounded),
                        label: Text(_session.isLast ? 'Selesaikan' : 'Berikutnya'),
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
}
