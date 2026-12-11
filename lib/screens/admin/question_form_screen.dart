import 'package:flutter/material.dart';

import '../../core/app_constants.dart';
import '../../models/quiz_question.dart';
import '../../services/database_service.dart';

class QuestionFormScreen extends StatefulWidget {
  const QuestionFormScreen({super.key, this.question});

  final QuizQuestion? question;

  @override
  State<QuestionFormScreen> createState() => _QuestionFormScreenState();
}

class _QuestionFormScreenState extends State<QuestionFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _questionController;
  late final TextEditingController _explanationController;
  late final List<TextEditingController> _optionControllers;
  late String _type;
  late String _category;
  late String _difficulty;
  late int _correctIndex;
  bool _saving = false;

  bool get _isEditing => widget.question != null;
  bool get _isTrueFalse => _type == 'true_false';

  @override
  void initState() {
    super.initState();
    final QuizQuestion? question = widget.question;
    _questionController = TextEditingController(text: question?.text ?? '');
    _explanationController = TextEditingController(text: question?.explanation ?? '');
    _type = question?.type ?? 'multiple_choice';
    _category = question?.category ?? 'Pemrograman';
    _difficulty = question?.difficulty ?? 'Mudah';
    _correctIndex = question?.correctIndex ?? 0;
    final List<String> sourceOptions = question?.options ?? const <String>['', '', '', ''];
    _optionControllers = List<TextEditingController>.generate(
      4,
      (int index) => TextEditingController(
        text: index < sourceOptions.length ? sourceOptions[index] : '',
      ),
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    _explanationController.dispose();
    for (final TextEditingController controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final QuizQuestion question;
      if (_isTrueFalse) {
        question = TrueFalseQuestion(
          id: widget.question?.id,
          text: _questionController.text,
          correctAnswer: _correctIndex == 0,
          category: _category,
          difficulty: _difficulty,
          explanation: _explanationController.text,
          createdAt: widget.question?.createdAt,
        );
      } else {
        question = MultipleChoiceQuestion(
          id: widget.question?.id,
          text: _questionController.text,
          options: _optionControllers.map((TextEditingController item) => item.text.trim()).toList(),
          correctIndex: _correctIndex,
          category: _category,
          difficulty: _difficulty,
          explanation: _explanationController.text,
          createdAt: widget.question?.createdAt,
        );
      }

      if (_isEditing) {
        await DatabaseService.instance.updateQuestion(question);
      } else {
        await DatabaseService.instance.insertQuestion(question);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ArgumentError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message.toString())));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal menyimpan pertanyaan.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Pertanyaan' : 'Tambah Pertanyaan')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text('Informasi soal', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 18),
                            DropdownButtonFormField<String>(
                              initialValue: _type,
                              decoration: const InputDecoration(labelText: 'Tipe pertanyaan', prefixIcon: Icon(Icons.tune_rounded)),
                              items: const <DropdownMenuItem<String>>[
                                DropdownMenuItem(value: 'multiple_choice', child: Text('Pilihan Ganda')),
                                DropdownMenuItem(value: 'true_false', child: Text('Benar / Salah')),
                              ],
                              onChanged: (String? value) {
                                if (value == null) return;
                                setState(() {
                                  _type = value;
                                  _correctIndex = 0;
                                });
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _questionController,
                              minLines: 3,
                              maxLines: 5,
                              decoration: const InputDecoration(labelText: 'Pertanyaan', alignLabelWithHint: true),
                              validator: (String? value) {
                                if (value == null || value.trim().length < 5) return 'Pertanyaan minimal 5 karakter.';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              initialValue: _category,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Kategori'),
                              items: AppConstants.categories
                                  .where((String item) => item != 'Semua')
                                  .map((String item) => DropdownMenuItem<String>(value: item, child: Text(item)))
                                  .toList(),
                              onChanged: (String? value) => setState(() => _category = value ?? _category),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              initialValue: _difficulty,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Kesulitan'),
                              items: AppConstants.difficulties
                                  .where((String item) => item != 'Semua')
                                  .map((String item) => DropdownMenuItem<String>(value: item, child: Text(item)))
                                  .toList(),
                              onChanged: (String? value) => setState(() => _difficulty = value ?? _difficulty),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text('Jawaban', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 8),
                            const Text('Pilih radio button pada jawaban yang benar.'),
                            const SizedBox(height: 16),
                            if (_isTrueFalse)
                              ...List<Widget>.generate(2, (int index) {
                                final String label = index == 0 ? 'Benar' : 'Salah';
                                return RadioListTile<int>(
                                  value: index,
                                  groupValue: _correctIndex,
                                  title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  contentPadding: EdgeInsets.zero,
                                  onChanged: (int? value) => setState(() => _correctIndex = value ?? 0),
                                );
                              })
                            else
                              ...List<Widget>.generate(4, (int index) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    children: <Widget>[
                                      Radio<int>(
                                        value: index,
                                        groupValue: _correctIndex,
                                        onChanged: (int? value) => setState(() => _correctIndex = value ?? 0),
                                      ),
                                      Expanded(
                                        child: TextFormField(
                                          controller: _optionControllers[index],
                                          decoration: InputDecoration(labelText: 'Opsi ${String.fromCharCode(65 + index)}'),
                                          validator: (String? value) {
                                            if (!_isTrueFalse && (value == null || value.trim().isEmpty)) {
                                              return 'Opsi wajib diisi.';
                                            }
                                            return null;
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: TextFormField(
                          controller: _explanationController,
                          minLines: 3,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            labelText: 'Penjelasan jawaban (opsional)',
                            alignLabelWithHint: true,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : const Icon(Icons.save_rounded),
                      label: Text(_isEditing ? 'Simpan Perubahan' : 'Tambahkan Pertanyaan'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}