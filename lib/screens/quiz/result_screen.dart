import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/quiz_attempt.dart';
import '../../models/quiz_question.dart';
import '../../services/quiz_service.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.attempt,
    required this.session,
  });

  final QuizAttempt attempt;
  final QuizSession session;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Hasil Kuis'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: <Widget>[
                      SizedBox(
                        width: 150,
                        height: 150,
                        child: Stack(
                          alignment: Alignment.center,
                          children: <Widget>[
                            SizedBox(
                              width: 150,
                              height: 150,
                              child: CircularProgressIndicator(
                                value: attempt.score / 100,
                                strokeWidth: 13,
                                strokeCap: StrokeCap.round,
                                backgroundColor: AppTheme.primary.withValues(alpha: 0.10),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text('${attempt.score}', style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w900)),
                                Text('Nilai ${attempt.grade}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(_headline(attempt.score), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Text(_message(attempt.score), textAlign: TextAlign.center, style: const TextStyle(height: 1.5)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(child: _ResultMetric(label: 'Benar', value: '${attempt.correctAnswers}/${attempt.totalQuestions}', icon: Icons.check_circle_rounded, color: AppTheme.secondary)),
                  const SizedBox(width: 12),
                  Expanded(child: _ResultMetric(label: 'Poin', value: '+${attempt.points}', icon: Icons.stars_rounded, color: Colors.orange)),
                ],
              ),
              const SizedBox(height: 24),
              Text('Ulasan jawaban', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              ...List<Widget>.generate(session.questions.length, (int index) {
                final QuizQuestion question = session.questions[index];
                final int? selected = question.id == null ? null : session.selectedAnswers[question.id];
                final bool correct = selected != null && question.isCorrect(selected);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                      childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                      leading: CircleAvatar(
                        backgroundColor: (correct ? AppTheme.secondary : AppTheme.danger).withValues(alpha: 0.12),
                        child: Icon(correct ? Icons.check_rounded : Icons.close_rounded, color: correct ? AppTheme.secondary : AppTheme.danger),
                      ),
                      title: Text('Soal ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(question.text, maxLines: 2, overflow: TextOverflow.ellipsis),
                      children: <Widget>[
                        Align(alignment: Alignment.centerLeft, child: Text(question.text, style: const TextStyle(fontWeight: FontWeight.w800, height: 1.4))),
                        const SizedBox(height: 12),
                        _AnswerLine(label: 'Jawabanmu', value: selected == null ? 'Tidak dijawab' : question.options[selected], color: correct ? AppTheme.secondary : AppTheme.danger),
                        const SizedBox(height: 8),
                        _AnswerLine(label: 'Jawaban benar', value: question.options[question.correctIndex], color: AppTheme.secondary),
                        if (question.explanation.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: AppTheme.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                            child: Text(question.explanation, style: const TextStyle(height: 1.45)),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(attempt),
                icon: const Icon(Icons.home_rounded),
                label: const Text('Kembali ke Beranda'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _headline(int score) {
    if (score >= 90) return 'Luar biasa!';
    if (score >= 75) return 'Kerja bagus!';
    if (score >= 60) return 'Terus berkembang!';
    return 'Jangan menyerah!';
  }

  String _message(int score) {
    if (score >= 90) return 'Pemahamanmu sangat kuat. Pertahankan konsistensinya.';
    if (score >= 75) return 'Hasilmu sudah baik. Tinjau beberapa soal yang masih keliru.';
    if (score >= 60) return 'Dasarnya sudah terbentuk. Gunakan ulasan untuk memperkuat konsep.';
    return 'Pelajari ulasan jawaban, lalu coba kembali dengan kategori yang sama.';
  }
}

class _ResultMetric extends StatelessWidget {
  const _ResultMetric({required this.label, required this.value, required this.icon, required this.color});

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: <Widget>[
            Icon(icon, color: color),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class _AnswerLine extends StatelessWidget {
  const _AnswerLine({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(width: 112, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
        Expanded(child: Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w800))),
      ],
    );
  }
}
