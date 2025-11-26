import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
//import 'package:intl/intl.dart'; // For date formatting

// A simple class to hold the result of our calculation
class AttendanceData {
  final String percentageText;
  final Color percentageColor;
  final int attended;
  final int total;
  final List<Map<String, dynamic>> sessions; // List of individual sessions

  AttendanceData({
    required this.percentageText, // Correct parameter name
    required this.percentageColor, // Correct parameter name
    this.attended = 0,
    this.total = 0,
    this.sessions = const [],
  });
}

class StudentSubjectDetailsScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const StudentSubjectDetailsScreen({
    Key? key,
    required this.subjectId,
    required this.subjectName,
  }) : super(key: key);

  @override
  State<StudentSubjectDetailsScreen> createState() => _StudentSubjectDetailsScreenState();
}

class _StudentSubjectDetailsScreenState extends State<StudentSubjectDetailsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  late Future<AttendanceData> _attendanceData;

  @override
  void initState() {
    super.initState();
    _attendanceData = _calculateAttendance();
  }

  /// Calculates the student's attendance percentage AND gets the list of sessions.
  Future<AttendanceData> _calculateAttendance() async {
    final studentUid = _auth.currentUser?.uid;
    if (studentUid == null) {
      //
      // vvv --- FIX #1 --- vvv
      //
      return AttendanceData(percentageText: 'Error', percentageColor: Colors.red);
    }

    int totalLectures = 0;
    int attendedLectures = 0;
    List<Map<String, dynamic>> sessionsList = []; 

    try {
      // 1. Get all attendance sessions for this subject
      QuerySnapshot sessionsSnapshot = await _firestore
          .collection('subjects')
          .doc(widget.subjectId)
          .collection('attendance')
          .orderBy('dateTimestamp', descending: true) // Newest first
          .get();

      if (sessionsSnapshot.docs.isEmpty) {
        //
        // vvv --- FIX #2 --- vvv
        //
        return AttendanceData(percentageText: 'N/A', percentageColor: Colors.grey[600]!);
      }

      // 2. Loop through each session
      for (var sessionDoc in sessionsSnapshot.docs) {
        final data = sessionDoc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        final presentList = List<String>.from(data['presentList'] ?? []);
        final absentList = List<String>.from(data['absentList'] ?? []);

        // 3. Check if this student was marked present or absent
        if (presentList.contains(studentUid)) {
          attendedLectures++;
          totalLectures++;
          sessionsList.add({'date': sessionDoc.id, 'status': 'Present'});
        } else if (absentList.contains(studentUid)) {
          totalLectures++;
          sessionsList.add({'date': sessionDoc.id, 'status': 'Absent'});
        }
      }

      if (totalLectures == 0) {
        //
        // vvv --- FIX #3 --- vvv
        //
        return AttendanceData(percentageText: 'N/A', percentageColor: Colors.grey[600]!);
      }

      // 4. Calculate percentage
      double percentage = (attendedLectures / totalLectures) * 100;
      
      //
      // vvv --- FIX #4 --- vvv
      //
      return AttendanceData(
        percentageText: '${percentage.toStringAsFixed(0)}%', // e.g., "85%"
        percentageColor: percentage < 70 ? Colors.red : Colors.green, // Red if below 70
        attended: attendedLectures,
        total: totalLectures,
        sessions: sessionsList,
      );

    } catch (e) {
      return AttendanceData(percentageText: 'Error', percentageColor: Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subjectName),
      ),
      body: FutureBuilder<AttendanceData>(
        future: _attendanceData,
        builder: (context, snapshot) {
          // 1. While loading
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          // 2. If Error
          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.percentageText == 'Error') {
            return Center(
              child: Text(
                'Could not load attendance',
                style: TextStyle(color: Colors.red, fontSize: 18),
              ),
            );
          }
          
          // 3. If Success, get the data
          final data = snapshot.data!;
          //
          // vvv --- FIX #5 --- vvv
          //
          final String text = data.percentageText;
          final Color color = data.percentageColor;
          //
          // ^^^ --- END OF FIX --- ^^^
          //
          final int attended = data.attended;
          final int total = data.total;

          return Column(
            children: [
              // --- TOP SUMMARY SECTION ---
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32.0),
                child: Column(
                  children: [
                    Text(
                      'Your Attendance',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.black54,
                      ),
                    ),
                    SizedBox(height: 20),
                    Text(
                      text,
                      style: TextStyle(
                        fontSize: 80,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    SizedBox(height: 10),
                    if (text != 'N/A' && text != 'Error')
                      Text(
                        'You attended $attended out of $total lectures.',
                        style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                      ),
                    if (text == 'N/A')
                      Text(
                        'Your attendance has not been marked yet.',
                        style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                      ),
                  ],
                ),
              ),
              Divider(height: 1),

              // --- NEW: LIST OF DATES ---
              Expanded(
                child: ListView.builder(
                  itemCount: data.sessions.length,
                  itemBuilder: (context, index) {
                    final session = data.sessions[index];
                    final bool isPresent = session['status'] == 'Present';

                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ListTile(
                        leading: Icon(
                          isPresent ? Icons.check_circle : Icons.cancel,
                          color: isPresent ? Colors.green : Colors.red,
                        ),
                        title: Text(
                          session['date'], // e.g., "07-11-2025"
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        trailing: Text(
                          session['status'],
                          style: TextStyle(
                            color: isPresent ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}