import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_project/screens/add_schedule_screen.dart';

class CreateSubjectScreen extends StatefulWidget {
  const CreateSubjectScreen({Key? key}) : super(key: key);

  @override
  State<CreateSubjectScreen> createState() => _CreateSubjectScreenState();
}

class _CreateSubjectScreenState extends State<CreateSubjectScreen> {
  final _subjectNameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  final User? currentUser = FirebaseAuth.instance.currentUser;

  String? _selectedAcademicCourse;
  
  final List<String> _academicCourses = [
    'MCA I',
    'MCA II',
    'BE I',
    'BE II',
    'BE III',
    'BE IV'
  ];

  @override
  void dispose() {
    _subjectNameController.dispose();
    super.dispose();
  }

  //
  // 
  //
  Future<void> _createSubject() async {
    if (!_formKey.currentState!.validate() || currentUser == null) {
      return;
    }

    if (_selectedAcademicCourse == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an academic course.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 
      // 
      // 
      final CollectionReference subjectsCollection =
          FirebaseFirestore.instance.collection('subjects');

      DocumentReference docRef = await subjectsCollection.add({
        'subjectName': _subjectNameController.text.trim(),
        'academicCourse': _selectedAcademicCourse,
        'teacherId': currentUser!.uid,
        'teacherEmail': currentUser!.email,
        'createdAt': Timestamp.now(),
      });
      // --- END OF FIX ---

      // This part is still correct. We pass the new Subject ID
      // to the AddScheduleScreen.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => AddScheduleScreen(courseId: docRef.id),
        ),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create subject: $e')),
      );
    }
  }
  //
  // ^^^ --- THIS FUNCTION IS NOW FIXED --- ^^^
  //

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Subject'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _subjectNameController,
                decoration: const InputDecoration(
                  labelText: 'Enter the subject name (e.g., "Science")',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value!.isEmpty ? 'Please enter a subject name' : null,
              ),
              const SizedBox(height: 16),
              
              DropdownButtonFormField<String>(
                value: _selectedAcademicCourse,
                decoration: const InputDecoration(
                  labelText: 'Academic Course',
                  border: OutlineInputBorder(),
                ),
                hint: const Text('Select Academic Course'),
                items: _academicCourses.map((course) {
                  return DropdownMenuItem(
                    value: course,
                    child: Text(course),
                  );
                }).toList(),
                onChanged: (newValue) {
                  setState(() {
                    _selectedAcademicCourse = newValue;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select an academic course';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              const Text(
                'To create a subject:\n - Enter the subject name\n - Select the academic course',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0055D3), // Using your side menu color
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _isLoading ? null : _createSubject,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Create',
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}