import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class JoinSubjectScreen extends StatefulWidget {
  const JoinSubjectScreen({Key? key}) : super(key: key);

  @override
  _JoinSubjectScreenState createState() => _JoinSubjectScreenState();
}

class _JoinSubjectScreenState extends State<JoinSubjectScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _selectedCourse;
  final List<String> _academicCourses = [
    'MCA I',
    'MCA II',
    'BE I',
    'BE II',
    'BE III',
    'BE IV',
  ];

  Set<String> _joinedSubjectIds = {}; 
  bool _isLoadingJoinedSubjects = true; 

  @override
  void initState() {
    super.initState();
    _loadJoinedSubjects();
  }

  Future<void> _loadJoinedSubjects() async {
    User? currentUser = _auth.currentUser;
    if (currentUser == null) return;
    
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('students')
          .doc(currentUser.uid)
          .collection('mySubjects')
          .get();
      
      final ids = snapshot.docs.map((doc) => doc.id).toSet();
      
      if (mounted) {
        setState(() {
          _joinedSubjectIds = ids;
          _isLoadingJoinedSubjects = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingJoinedSubjects = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading your subjects: $e')),
        );
      }
    }
  }

  //
  // vvv --- THIS FUNCTION IS NOW UPDATED --- vvv
  //
  Future<void> _joinSubject(String subjectId, Map<String, dynamic> subjectData) async {
    User? currentUser = _auth.currentUser;
    if (currentUser == null) return; 

    // Get student's user document to find their name
    DocumentSnapshot studentDoc = await _firestore.collection('users').doc(currentUser.uid).get();
    String studentName = (studentDoc.data() as Map<String, dynamic>)['fullName'] ?? 'Unknown Student';
    
    try {
      // Create a batch to do both updates at once
      WriteBatch batch = _firestore.batch();

      // 1. Add subject to student's private list
      final studentSubjectRef = _firestore
          .collection('students')
          .doc(currentUser.uid)
          .collection('mySubjects')
          .doc(subjectId);
          
      batch.set(studentSubjectRef, {
        'subjectName': subjectData['subjectName'],
        'teacherEmail': subjectData['teacherEmail'],
        'academicCourse': subjectData['academicCourse'],
        'originalSubjectId': subjectId,
        'joinedAt': FieldValue.serverTimestamp(),
      });

      // 2. Add student to teacher's public enrollment list
      final teacherEnrollmentRef = _firestore
          .collection('subjects')
          .doc(subjectId)
          .collection('enrolledStudents')
          .doc(currentUser.uid); // Use student UID as the doc ID
          
      batch.set(teacherEnrollmentRef, {
        'studentName': studentName,
        'studentEmail': currentUser.email,
        'joinedAt': FieldValue.serverTimestamp(),
      });

      // Commit both writes
      await batch.commit();

      if (mounted) {
        setState(() {
          _joinedSubjectIds.add(subjectId);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Joined ${subjectData['subjectName']}!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error joining subject: $e')),
        );
      }
    }
  }
  //
  // ^^^ --- THIS FUNCTION IS NOW UPDATED --- ^^^
  //

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Join a Subject"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "1. Select Academic Course",
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[50],
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              hint: Text("Select Course"),
              value: _selectedCourse,
              items: _academicCourses.map((String course) {
                return DropdownMenuItem<String>(
                  value: course,
                  child: Text(course),
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedCourse = newValue; 
                });
              },
            ),
            SizedBox(height: 24),
            Text(
              "2. Join a Subject",
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            
            if (_isLoadingJoinedSubjects)
              Expanded(
                child: Center(child: CircularProgressIndicator())
              )
            else if (_selectedCourse == null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      "Please select a course to see available subjects.",
                      style: TextStyle(color: Colors.grey[600], fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: _buildSubjectList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('subjects')
          .where('academicCourse', isEqualTo: _selectedCourse)
          .snapshots(),
          
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              "No subjects available for $_selectedCourse.",
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
          );
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
            
            bool isJoined = _joinedSubjectIds.contains(doc.id);

            return Card(
              margin: EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: ListTile(
                title: Text(data['subjectName'] ?? 'No Name', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("Teacher: ${data['teacherEmail'] ?? 'N/A'}"),
                trailing: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isJoined ? Colors.grey : Colors.blue.shade700,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isJoined ? null : () {
                    _joinSubject(doc.id, data);
                  },
                  child: Text(isJoined ? "Joined" : "Join"),
                ),
              ),
            );
          },
        );
      },
    );
  }
}