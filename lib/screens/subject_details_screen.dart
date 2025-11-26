import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_project/screens/take_attendance_screen.dart'; 
import 'package:intl/intl.dart'; 

class SubjectDetailsScreen extends StatefulWidget {
  final String subjectId;

  const SubjectDetailsScreen({Key? key, required this.subjectId}) : super(key: key);

  @override
  State<SubjectDetailsScreen> createState() => _SubjectDetailsScreenState();
}

class _SubjectDetailsScreenState extends State<SubjectDetailsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _subjectName = 'Loading...';

  int _selectedIndex = 0; // 0 for Attendance, 1 for Students

  @override
  void initState() {
    super.initState();
    _fetchSubjectName();
  }

  Future<void> _fetchSubjectName() async {
    try {
      DocumentSnapshot doc = await _firestore.collection('subjects').doc(widget.subjectId).get();
      if (doc.exists && mounted) {
        setState(() {
          _subjectName = doc.get('subjectName');
        });
      }
    } catch (e) {
      // Handle error
    }
  }

  void _createNewAttendanceSession() {
    String todayDate = DateFormat('dd-MM-yyyy').format(DateTime.now());
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TakeAttendanceScreen(
          subjectId: widget.subjectId,
          attendanceSessionId: todayDate, 
        ),
      ),
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _removeStudent(String studentId, String studentName) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final bool isMounted = mounted;

    try {
      WriteBatch batch = _firestore.batch();

      final teacherEnrollmentRef = _firestore
          .collection('subjects')
          .doc(widget.subjectId)
          .collection('enrolledStudents')
          .doc(studentId);
      batch.delete(teacherEnrollmentRef);

      final studentSubjectRef = _firestore
          .collection('students')
          .doc(studentId)
          .collection('mySubjects')
          .doc(widget.subjectId);
      batch.delete(studentSubjectRef);

      await batch.commit();

      if (!isMounted) return;
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Removed $studentName from subject'),
          backgroundColor: Colors.green,
        ),
      );

    } catch (e) {
      if (!isMounted) return;
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Error removing student: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showRemoveStudentDialog(String studentId, String studentName) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Remove Student?'),
          content: Text('Are you sure you want to remove "$studentName" from this subject? They will be unenrolled.'),
          actions: [
            TextButton(
              child: Text('Cancel'),
              onPressed: () => Navigator.pop(dialogContext),
            ),
            TextButton(
              child: Text('Remove'),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(dialogContext);
                _removeStudent(studentId, studentName);
              },
            ),
          ],
        );
      },
    );
  }

  //
  // vvv --- NEW FUNCTIONS TO DELETE ATTENDANCE --- vvv
  //
  Future<void> _deleteAttendanceSession(String sessionId) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final bool isMounted = mounted;

    try {
      await _firestore
          .collection('subjects')
          .doc(widget.subjectId)
          .collection('attendance')
          .doc(sessionId)
          .delete();

      if (!isMounted) return;
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Attendance for $sessionId deleted'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!isMounted) return;
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Error deleting attendance: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteAttendanceDialog(String sessionId) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Delete Attendance?'),
          content: Text('Are you sure you want to delete the attendance record for "$sessionId"? This cannot be undone.'),
          actions: [
            TextButton(
              child: Text('Cancel'),
              onPressed: () => Navigator.pop(dialogContext),
            ),
            TextButton(
              child: Text('Delete'),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(dialogContext);
                _deleteAttendanceSession(sessionId);
              },
            ),
          ],
        );
      },
    );
  }
  //
  // ^^^ --- END OF NEW FUNCTIONS --- ^^^
  //

  @override
  Widget build(BuildContext context) {
    final List<Widget> _widgetOptions = <Widget>[
      _buildAttendanceList(), // Index 0
      _buildEnrolledStudentsList(), // Index 1
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_subjectName),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt),
            label: 'Attendance',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Students',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue.shade700,
        onTap: _onItemTapped,
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              child: Icon(Icons.playlist_add_check),
              onPressed: _createNewAttendanceSession,
              tooltip: 'Take Attendance',
            )
          : null, 
    );
  }

  // --- WIDGET FOR "COURSE LESSON DATES" (Index 0) ---
  Widget _buildAttendanceList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('subjects')
          .doc(widget.subjectId)
          .collection('attendance')
          .orderBy('dateTimestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                "No attendance has been taken yet.",
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),
            ),
          );
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
            String sessionDate = doc.id;

            return Card(
              margin: EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                  sessionDate,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                subtitle: Text(
                  "${data['presentCount'] ?? 0} Participants, ${data['absentCount'] ?? 0} Absent",
                  style: TextStyle(color: Colors.black54),
                ),
                //
                // vvv --- THIS IS THE FIXED MENU --- vvv
                //
                trailing: PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert),
                  onSelected: (String value) {
                    if (value == 'delete') {
                      _showDeleteAttendanceDialog(sessionDate);
                    }
                  },
                  itemBuilder: (BuildContext context) {
                    return [
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 10),
                            Text('Delete Record'),
                          ],
                        ),
                      ),
                    ];
                  },
                ),
                //
                // ^^^ --- END OF FIXED MENU --- ^^^
                //
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TakeAttendanceScreen(
                        subjectId: widget.subjectId,
                        attendanceSessionId: sessionDate, 
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  // --- WIDGET FOR "ENROLLED STUDENTS" (Index 1) ---
  Widget _buildEnrolledStudentsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('subjects')
          .doc(widget.subjectId)
          .collection('enrolledStudents')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                "No students have joined this subject yet.",
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),
            ),
          );
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
            
            String studentId = doc.id; 
            String studentName = data['studentName'] ?? 'No Name';

            return Card(
              margin: EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(Icons.person),
                ),
                title: Text(studentName),
                subtitle: Text(data['studentEmail'] ?? 'No Email'),
                trailing: PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert),
                  onSelected: (String value) {
                    if (value == 'remove') {
                      _showRemoveStudentDialog(studentId, studentName);
                    }
                  },
                  itemBuilder: (BuildContext context) {
                    return [
                      PopupMenuItem<String>(
                        value: 'remove',
                        child: Row(
                          children: [
                            Icon(Icons.person_remove, color: Colors.red),
                            SizedBox(width: 10),
                            Text('Remove Student'),
                          ],
                        ),
                      ),
                    ];
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}