import 'package:flutter/material.dart';

import '../../core/app_constants.dart';
import '../../core/app_theme.dart';
import '../../models/quiz_question.dart';
import '../../services/database_service.dart';
import '../../widgets/empty_state.dart';
import 'question_form_screen.dart';

class QuestionListScreen extends StatefulWidget {
  const QuestionListScreen({super.key, this.onChanged, this.bottom});

  /// Tab navigasi modul Kuis, ditempatkan di bawah judul halaman.
  final PreferredSizeWidget? bottom;

  final VoidCallback? onChanged;

  @override
  State<QuestionListScreen> createState() => _QuestionListScreenState();
}

class _QuestionListScreenState extends State<QuestionListScreen> {
  List<QuizQuestion> _questions = <QuizQuestion>[];
  bool _loading = true;
  String _category = 'Semua';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() => _loading = true);
    final List<QuizQuestion> data = await DatabaseService.instance.getQuestions(category: _category);
    if (!mounted) return;
    setState(() {
      _questions = data;
      _loading = false;
    });
  }

  List<QuizQuestion> get _filteredQuestions {
    final String query = _query.trim().toLowerCase();
    if (query.isEmpty) return _questions;
    return _questions.where((QuizQuestion item) {
      return item.text.toLowerCase().contains(query) || item.difficulty.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _openForm([QuizQuestion? question]) async {
    final bool? changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => QuestionFormScreen(question: question)),
    );
    if (changed == true) {
      await _loadQuestions();
      widget.onChanged?.call();
    }
  }

  Future<void> _delete(QuizQuestion question) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Hapus pertanyaan?'),
        content: Text('Pertanyaan “${question.text}” akan dihapus permanen.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true || question.id == null) return;
    await DatabaseService.instance.deleteQuestion(question.id!);
    await _loadQuestions();
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank Pertanyaan'),
        bottom: widget.bottom,
        actions: <Widget>[
          IconButton(onPressed: _loadQuestions, icon: const Icon(Icons.refresh_rounded), tooltip: 'Muat ulang'),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Soal'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Column(
              children: <Widget>[
                TextField(
                  onChanged: (String value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    hintText: 'Cari pertanyaan atau tingkat kesulitan...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: AppConstants.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (BuildContext context, int index) {
                      final String item = AppConstants.categories[index];
                      return ChoiceChip(
                        label: Text(item),
                        selected: _category == item,
                        onSelected: (_) {
                          setState(() => _category = item);
                          _loadQuestions();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filteredQuestions.isEmpty
                    ? EmptyState(
                        icon: Icons.quiz_outlined,
                        title: 'Belum ada pertanyaan',
                        message: 'Tambahkan pertanyaan baru atau ubah filter kategori.',
                        action: FilledButton.icon(
                          onPressed: () => _openForm(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Tambah Pertanyaan'),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadQuestions,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                          itemCount: _filteredQuestions.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (BuildContext context, int index) {
                            final QuizQuestion question = _filteredQuestions[index];
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: <Widget>[
                                              _Badge(label: question.category, color: AppTheme.primary),
                                              _Badge(label: question.difficulty, color: AppTheme.secondary),
                                              _Badge(label: question.typeLabel, color: Colors.orange),
                                            ],
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          onSelected: (String value) {
                                            if (value == 'edit') _openForm(question);
                                            if (value == 'delete') _delete(question);
                                          },
                                          itemBuilder: (_) => const <PopupMenuEntry<String>>[
                                            PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Edit'))),
                                            PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline_rounded), title: Text('Hapus'))),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    Text(question.text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.45)),
                                    const SizedBox(height: 12),
                                    Text('Jawaban: ${question.options[question.correctIndex]}', style: const TextStyle(color: AppTheme.secondary, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}
