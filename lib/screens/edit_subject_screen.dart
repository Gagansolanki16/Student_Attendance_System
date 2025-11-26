import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_project/screens/home_screen.dart'; // Teacher's dashboard
import 'package:intl/intl.dart'; // For Date/Time formatting

class EditSubjectScreen extends StatefulWidget {
  final String courseId;

  const EditSubjectScreen({Key? key, required this.courseId}) : super(key: key);

  @override
  _EditSubjectScreenState createState() => _EditSubjectScreenState();
}

class _EditSubjectScreenState extends State<EditSubjectScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Controllers
  late TextEditingController _subjectNameController;
  late TextEditingController _startDateController;
  late TextEditingController _endDateController;
  late TextEditingController _startTimeController;
  late TextEditingController _endTimeController;

  String? _selectedAcademicCourse;
  
  // --- NEW: We must store the *original* course ---
  String? _originalAcademicCourse;
  
  String? _scheduleId;

  final List<String> _academicCourses = [
    'MCA I',
    'MCA II',
    'BE I',
    'BE II',
    'BE III',
    'BE IV',
  ];

  final Map<String, bool> _days = {
    'Mon': false,
    'Tue': false,
    'Wed': false,
    'Thu': false,
    'Fri': false,
    'Sat': false,
  };

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _subjectNameController = TextEditingController();
    _startDateController = TextEditingController();
    _endDateController = TextEditingController();
    _startTimeController = TextEditingController();
    _endTimeController = TextEditingController();
    _fetchData();
  }

  @override
  void dispose() {
    _subjectNameController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() { _isLoading = true; });
    try {
      final subjectRef = _firestore
          .collection('subjects')
          .doc(widget.courseId);
          
      final docSnapshot = await subjectRef.get();

      if (docSnapshot.exists && mounted) {
        final data = docSnapshot.data() as Map<String, dynamic>;
        _subjectNameController.text = data['subjectName'] ?? '';
        
        String? loadedCourse = data['academicCourse'] as String?;
        //
        // vvv --- THIS IS THE FIX --- vvv
        //
        _originalAcademicCourse = loadedCourse; // Store the original course
        //
        // ^^^ --- END OF FIX --- ^^^
        //
        if (loadedCourse != null && _academicCourses.contains(loadedCourse)) {
          _selectedAcademicCourse = loadedCourse;
        }
      }

      final scheduleQuery = await subjectRef.collection('schedules').limit(1).get();
      
      if (scheduleQuery.docs.isNotEmpty && mounted) {
        final scheduleDoc = scheduleQuery.docs.first;
        _scheduleId = scheduleDoc.id; 
        
        final data = scheduleDoc.data(); 

        _startDateController.text = data['startDate'] ?? '';
        _endDateController.text = data['endDate'] ?? '';
        _startTimeController.text = data['startTime'] ?? '';
        _endTimeController.text = data['endTime'] ?? '';
        
        List<String> daysFromDb = List<String>.from(data['days'] ?? []);
        for (String day in daysFromDb) {
          if (_days.containsKey(day)) {
            _days[day] = true;
          }
        }
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load subject: $e')),
        );
        Navigator.of(context).pop(); 
      }
    } finally {
      if (mounted) {
        setState(() { _isLoading = false; });
      }
    }
  }

  //
  // vvv --- THIS FUNCTION IS NOW 100% CORRECTED --- vvv
  //
  Future<void> _updateSubjectAndSchedule() async {
    if (!_formKey.currentState!.validate()) return;
    
    final selectedDays = _days.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    if (selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one day.')),
      );
      return;
    }

    setState(() { _isSaving = true; });

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      WriteBatch batch = _firestore.batch();
      final subjectRef = _firestore.collection('subjects').doc(widget.courseId);

      // Check if the academic course has changed
      final bool courseHasChanged = _originalAcademicCourse != _selectedAcademicCourse;

      // 1. Update the main Subject Document
      batch.update(subjectRef, {
        'subjectName': _subjectNameController.text.trim(),
        'academicCourse': _selectedAcademicCourse,
        'updatedAt': Timestamp.now(),
      });

      // 2. Update the Schedule Document
      if (_scheduleId != null) {
        final scheduleRef = subjectRef.collection('schedules').doc(_scheduleId);
        batch.update(scheduleRef, {
          'startDate': _startDateController.text,
          'endDate': _endDateController.text,
          'startTime': _startTimeController.text,
          'endTime': _endTimeController.text,
          'days': selectedDays,
          'subjectName': _subjectNameController.text.trim(), 
          'academicCourse': _selectedAcademicCourse, 
        });
      }

      // 3. Get all enrolled students
      QuerySnapshot enrolledStudents = await subjectRef.collection('enrolledStudents').get();

      for (var studentDoc in enrolledStudents.docs) {
        String studentId = studentDoc.id;
        final studentSubjectRef = _firestore
            .collection('students')
            .doc(studentId)
            .collection('mySubjects')
            .doc(widget.courseId);

        if (courseHasChanged) {
          // --- COURSE IS DIFFERENT: UNENROLL STUDENT ---
          batch.delete(studentDoc.reference); // Remove from teacher's list
          batch.delete(studentSubjectRef); // Remove from student's list
        } else {
          // --- COURSE IS THE SAME: UPDATE STUDENT'S COPY ---
          batch.update(studentSubjectRef, {
            'subjectName': _subjectNameController.text.trim(),
          });
        }
      }

      // 5. Commit all updates
      await batch.commit();

      if (mounted) {
        scaffoldMessenger.showSnackBar(
          const SnackBar(content: Text('Subject updated successfully!'), backgroundColor: Colors.green,),
        );
        navigator.pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const HomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() { _isSaving = false; });
        scaffoldMessenger.showSnackBar(
          SnackBar(content: Text('Failed to update subject: $e')),
        );
      }
    }
  }

  // --- Helper Functions for Date/Time Pickers ---
  Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      controller.text = DateFormat('MM/dd/yyyy').format(picked);
    }
  }

  Future<void> _selectTime(BuildContext context, TextEditingController controller) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      final now = DateTime.now();
      final dt = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
      controller.text = DateFormat('HH:mm').format(dt); 
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Subject'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20.0),
                children: [
                  TextFormField(
                    controller: _subjectNameController,
                    decoration: const InputDecoration(
                      labelText: 'Subject Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a subject name';
                      }
                      return null;
                    },
                  ),
  
                  const SizedBox(height: 24),
                  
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

                  TextFormField(
                    controller: _startDateController,
                    decoration: InputDecoration(
                      labelText: 'Course Start Date',
                      suffixIcon: IconButton(
                        icon: Icon(Icons.calendar_today),
                        onPressed: () => _selectDate(context, _startDateController),
                      ),
                    ),
                    readOnly: true,
                    validator: (val) => val!.isEmpty ? 'Please select a start date' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  TextFormField(
                    controller: _endDateController,
                    decoration: InputDecoration(
                      labelText: 'Course End Date',
                      suffixIcon: IconButton(
                        icon: Icon(Icons.calendar_today),
                        onPressed: () => _selectDate(context, _endDateController),
                      ),
                    ),
                    readOnly: true,
                    validator: (val) => val!.isEmpty ? 'Please select an end date' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  TextFormField(
                    controller: _startTimeController,
                    decoration: InputDecoration(
                      labelText: 'Course Start Time',
                      suffixIcon: IconButton(
                        icon: Icon(Icons.access_time),
                        onPressed: () => _selectTime(context, _startTimeController),
                      ),
                    ),
                    readOnly: true,
                    validator: (val) => val!.isEmpty ? 'Please select a start time' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  TextFormField(
                    controller: _endTimeController,
                    decoration: InputDecoration(
                      labelText: 'Course End Time',
                      suffixIcon: IconButton(
                        icon: Icon(Icons.access_time),
                        onPressed: () => _selectTime(context, _endTimeController),
                      ),
                    ),
                    readOnly: true,
                    validator: (val) => val!.isEmpty ? 'Please select an end time' : null,
                  ),
                  const SizedBox(height: 24),
                  
                  Text('Select days of the week:', style: Theme.of(context).textTheme.titleMedium),
                  Wrap(
                    spacing: 4.0,
                    children: _days.keys.map((String key) {
                      return ChoiceChip(
                        label: Text(key),
                        selected: _days[key]!,
                        selectedColor: Colors.blue.shade700,
                        labelStyle: TextStyle(
                          color: _days[key]! ? Colors.white : Colors.black,
                        ),
                        onSelected: (bool selected) {
                          setState(() {
                            _days[key] = selected;
                          });
                        },
                      );
                    }).toList(),
                  ),
  
                  const SizedBox(height: 32),
                  
                  ElevatedButton(
                    onPressed: _isSaving ? null : _updateSubjectAndSchedule,
                    child: _isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Save Changes'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}