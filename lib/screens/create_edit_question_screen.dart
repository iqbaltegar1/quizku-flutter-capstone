import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/question.dart';
import '../models/quiz.dart';
import '../services/database_service.dart';

class CreateEditQuestionScreen extends StatefulWidget {
  final Quiz quiz;
  final Question? question;

  const CreateEditQuestionScreen({
    super.key,
    required this.quiz,
    this.question,
  });

  @override
  State<CreateEditQuestionScreen> createState() =>
      _CreateEditQuestionScreenState();
}

class _CreateEditQuestionScreenState extends State<CreateEditQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _questionTextController = TextEditingController();
  final _optionAController = TextEditingController();
  final _optionBController = TextEditingController();
  final _optionCController = TextEditingController();
  final _optionDController = TextEditingController();
  String _correctAnswer = 'A';
  String? _questionPhotoPath;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.question != null) {
      _questionTextController.text = widget.question!.questionText;
      _optionAController.text = widget.question!.optionA;
      _optionBController.text = widget.question!.optionB;
      _optionCController.text = widget.question!.optionC;
      _optionDController.text = widget.question!.optionD;
      _correctAnswer = widget.question!.correctAnswer;
      _questionPhotoPath = widget.question!.questionPhoto;
    }
  }

  @override
  void dispose() {
    _questionTextController.dispose();
    _optionAController.dispose();
    _optionBController.dispose();
    _optionCController.dispose();
    _optionDController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          _questionPhotoPath = image.path;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Image Source'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            if (_questionPhotoPath != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Remove Photo',
                    style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _questionPhotoPath = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveQuestion() async {
    if (_formKey.currentState!.validate()) {
      final question = Question(
        id: widget.question?.id,
        quizId: widget.quiz.id!,
        questionText: _questionTextController.text.trim(),
        questionPhoto: _questionPhotoPath,
        optionA: _optionAController.text.trim(),
        optionB: _optionBController.text.trim(),
        optionC: _optionCController.text.trim(),
        optionD: _optionDController.text.trim(),
        correctAnswer: _correctAnswer,
      );

      if (widget.question == null) {
        await DatabaseService.instance.createQuestion(question);
      } else {
        await DatabaseService.instance.updateQuestion(question);
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.question == null ? 'Create Question' : 'Edit Question'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            TextFormField(
              controller: _questionTextController,
              decoration: const InputDecoration(
                labelText: 'Question Text',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              validator: (value) =>
                  value!.isEmpty ? 'Please enter question text' : null,
            ),
            const SizedBox(height: 16),

            // Question Photo
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Text('Question Photo',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.add_photo_alternate),
                          onPressed: _showImageSourceDialog,
                        ),
                      ],
                    ),
                    if (_questionPhotoPath != null) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_questionPhotoPath!),
                          height: 200,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Options
            TextFormField(
              controller: _optionAController,
              decoration: const InputDecoration(
                labelText: 'Option A',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value!.isEmpty ? 'Please enter option A' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _optionBController,
              decoration: const InputDecoration(
                labelText: 'Option B',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value!.isEmpty ? 'Please enter option B' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _optionCController,
              decoration: const InputDecoration(
                labelText: 'Option C',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value!.isEmpty ? 'Please enter option C' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _optionDController,
              decoration: const InputDecoration(
                labelText: 'Option D',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value!.isEmpty ? 'Please enter option D' : null,
            ),
            const SizedBox(height: 16),

            // Correct Answer
            DropdownButtonFormField<String>(
              initialValue: _correctAnswer,
              decoration: const InputDecoration(
                labelText: 'Correct Answer',
                border: OutlineInputBorder(),
              ),
              items: ['A', 'B', 'C', 'D'].map((option) {
                return DropdownMenuItem(
                  value: option,
                  child: Text('Option $option'),
                );
              }).toList(),
              onChanged: (value) => setState(() => _correctAnswer = value!),
            ),
            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: _saveQuestion,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(widget.question == null
                  ? 'Create Question'
                  : 'Update Question'),
            ),
          ],
        ),
      ),
    );
  }
}
