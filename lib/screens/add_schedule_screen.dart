import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Assuming your HomeScreen is the teacher's dashboard
import 'package:flutter_project/screens/home_screen.dart'; 

class AddScheduleScreen extends StatefulWidget {
  final String courseId; 
  
  const AddScheduleScreen({Key? key, required this.courseId}) : super(key: key);

  @override
  _AddScheduleScreenState createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends State<AddScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();
  final _startTimeController = TextEditingController();
  final _endTimeController = TextEditingController();
  bool _isLoading = false;

  String _subjectName = '...';
  String _academicCourse = '...';

  // --- FIX #1: "Sun" is removed ---
  final Map<String, bool> _days = {
    'Mon': false,
    'Tue': false,
    'Wed': false,
    'Thu': false,
    'Fri': false,
    'Sat': false,
  };

  @override
  void initState() {
    super.initState();
    _fetchSubjectDetails();
  }

  Future<void> _fetchSubjectDetails() async {
    try {
      DocumentSnapshot subjectDoc = await FirebaseFirestore.instance
          .collection('subjects')
          .doc(widget.courseId)
          .get();
      
      if (subjectDoc.exists && mounted) {
        setState(() {
          _subjectName = subjectDoc.get('subjectName');
          _academicCourse = subjectDoc.get('academicCourse');
        });
      }
    } catch (e) {
      // Handle error
    }
  }

  @override
  void dispose() {
    _startDateController.dispose();
    _endDateController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    super.dispose();
  }

  Future<void> _saveSchedule() async {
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

    setState(() { _isLoading = true; });

    try {
      // This path is correct
      await FirebaseFirestore.instance
          .collection('subjects') 
          .doc(widget.courseId)     
          .collection('schedules')  
          .add({
            'startDate': _startDateController.text,
            'endDate': _endDateController.text,
            'startTime': _startTimeController.text,
            'endTime': _endTimeController.text,
            'days': selectedDays, // This is the list, e.g., ['Mon', 'Fri']
            'subjectName': _subjectName,
            'academicCourse': _academicCourse, 
            'createdAt': Timestamp.now(),
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Schedule saved successfully!')),
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const HomeScreen()), 
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save schedule: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() { _isLoading = false; });
      }
    }
  }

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
      // Save as HH:mm (24-hour) for correct sorting
      controller.text = DateFormat('HH:mm').format(dt); 
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Add Schedule for $_subjectName'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _startDateController,
                decoration: InputDecoration(
                  labelText: 'Enter the course start date',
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
                  labelText: 'Enter the course end date',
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
                  labelText: 'Enter the course start time',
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
                  labelText: 'Enter the course end time',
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
                // --- FIX #2: Added .toList() ---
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
                }).toList(), // <-- This was the fix
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _isLoading ? null : _saveSchedule,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Save Schedule',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}