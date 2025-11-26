import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:intl/intl.dart'; // This import is not used, so I removed it.

// This enum will hold the state for each student
enum AttendanceStatus { pending, present, absent }

class TakeAttendanceScreen extends StatefulWidget {
  final String subjectId;
  final String attendanceSessionId; // e.g., "07-11-2025"

  const TakeAttendanceScreen({
    Key? key,
    required this.subjectId,
    required this.attendanceSessionId,
  }) : super(key: key);

  @override
  State<TakeAttendanceScreen> createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // This will hold the attendance status for each student
  Map<String, AttendanceStatus> _studentStatus = {};
  
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadEnrolledStudents();
  }

  Future<void> _loadEnrolledStudents() async {
    setState(() { _isLoading = true; });
    
    // 1. Get all students enrolled in this subject
    QuerySnapshot enrolledStudents = await _firestore
        .collection('subjects')
        .doc(widget.subjectId)
        .collection('enrolledStudents')
        .get();

    // 2. Check if attendance has already been taken for this day
    DocumentSnapshot attendanceDoc = await _firestore
        .collection('subjects')
        .doc(widget.subjectId)
        .collection('attendance')
        .doc(widget.attendanceSessionId) // e.g., "07-11-2025"
        .get();

    Map<String, AttendanceStatus> statuses = {};

    if (attendanceDoc.exists) {
      // If data exists, load it
      Map<String, dynamic> data = attendanceDoc.data() as Map<String, dynamic>;
      List<String> presentList = List<String>.from(data['presentList'] ?? []);
      List<String> absentList = List<String>.from(data['absentList'] ?? []);
      
      for (var doc in enrolledStudents.docs) {
        if (presentList.contains(doc.id)) {
          statuses[doc.id] = AttendanceStatus.present;
        } else if (absentList.contains(doc.id)) {
          statuses[doc.id] = AttendanceStatus.absent;
        } else {
          statuses[doc.id] = AttendanceStatus.pending;
        }
      }
    } else {
      // If no data exists, mark everyone as 'pending'
      for (var doc in enrolledStudents.docs) {
        statuses[doc.id] = AttendanceStatus.pending;
      }
    }
    
    if (mounted) {
      setState(() {
        _studentStatus = statuses;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveAttendance() async {
    setState(() { _isSaving = true; });

    List<String> presentList = [];
    List<String> absentList = [];

    _studentStatus.forEach((studentId, status) {
      if (status == AttendanceStatus.present) {
        presentList.add(studentId);
      } else if (status == AttendanceStatus.absent) {
        absentList.add(studentId);
      }
    });

    try {
      // Save the lists to the attendance document
      await _firestore
          .collection('subjects')
          .doc(widget.subjectId)
          .collection('attendance')
          .doc(widget.attendanceSessionId)
          .set({
            'date': widget.attendanceSessionId,
            'dateTimestamp': Timestamp.now(), // For sorting
            'presentList': presentList,
            'absentList': absentList,
            'presentCount': presentList.length,
            'absentCount': absentList.length,
          }, SetOptions(merge: true)); // 'merge: true' updates without overwriting

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Attendance Saved!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context); // Go back to the dates list
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() { _isSaving = false; });
      }
    }
  }

  void _markAll(AttendanceStatus status) {
    setState(() {
      _studentStatus.keys.forEach((studentId) {
        _studentStatus[studentId] = status;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.attendanceSessionId), // "07-11-2025"
        actions: [
          // "Save" button
          _isSaving
              ? Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : IconButton(
                  icon: Icon(Icons.save),
                  onPressed: _saveAttendance,
                  tooltip: 'Save Attendance',
                ),
          // "Mark All" menu
          if (!_isSaving && !_isLoading)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert),
              onSelected: (String value) {
                if (value == 'all_present') {
                  _markAll(AttendanceStatus.present);
                } else if (value == 'all_absent') {
                  _markAll(AttendanceStatus.absent);
                }
              },
              itemBuilder: (BuildContext context) {
                return [
                  PopupMenuItem<String>(
                    value: 'all_present',
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: 10),
                        Text('Mark All Present'),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'all_absent',
                    child: Row(
                      children: [
                        Icon(Icons.cancel, color: Colors.red),
                        SizedBox(width: 10),
                        Text('Mark All Absent'),
                      ],
                    ),
                  ),
                ];
              },
            ),
        ],
      ),
      //
      // vvv --- BODY IS NOW A COLUMN --- vvv
      //
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                //
                // --- 1. NEW ATTENDANCE SUMMARY WIDGET ---
                //
                _buildAttendanceSummary(),
                
                //
                // --- 2. STUDENT LIST ---
                //
                Expanded(
                  child: _buildStudentList(),
                ),
              ],
            ),
    );
  }

  //
  // vvv --- NEW WIDGET TO BUILD THE SUMMARY --- vvv
  //
  Widget _buildAttendanceSummary() {
    // Calculate counts directly from the state
    int total = _studentStatus.length;
    int present = _studentStatus.values.where((s) => s == AttendanceStatus.present).length;
    int absent = _studentStatus.values.where((s) => s == AttendanceStatus.absent).length;

    return Card(
      margin: const EdgeInsets.all(16.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildSummaryColumn("Total", total.toString(), Colors.blue),
            _buildSummaryColumn("Participants", present.toString(), Colors.green),
            _buildSummaryColumn("Absent", absent.toString(), Colors.red),
          ],
        ),
      ),
    );
  }

  // Helper widget for the summary columns
  Widget _buildSummaryColumn(String title, String count, Color color) {
    return Column(
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
        ),
        SizedBox(height: 4),
        Text(
          count,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }
  //
  // ^^^ --- END OF NEW WIDGETS --- ^^^
  //


  //
  // vvv --- NEW: EXTRACTED STUDENT LIST WIDGET --- vvv
  //
  Widget _buildStudentList() {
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
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data == null || snapshot.data!.docs.isEmpty) {
          return Center(child: Text("No students are enrolled in this subject."));
        }
        
        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
            String studentId = doc.id;
            AttendanceStatus currentStatus = _studentStatus[studentId] ?? AttendanceStatus.pending;

            return Card(
              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(Icons.person),
                ),
                title: Text(data['studentName'] ?? 'No Name'),
                subtitle: Text(data['studentEmail'] ?? 'No Email'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // "Absent" Button
                    IconButton(
                      icon: Icon(Icons.close),
                      color: currentStatus == AttendanceStatus.absent ? Colors.red : Colors.grey,
                      onPressed: () {
                        setState(() {
                          _studentStatus[studentId] = AttendanceStatus.absent;
                        });
                      },
                    ),
                    // "Present" Button
                    IconButton(
                      icon: Icon(Icons.check),
                      color: currentStatus == AttendanceStatus.present ? Colors.green : Colors.grey,
                      onPressed: () {
                        setState(() {
                          _studentStatus[studentId] = AttendanceStatus.present;
                        });
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}