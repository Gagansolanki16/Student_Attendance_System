import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_project/screens/create_subject_screen.dart'; 
import 'package:flutter_project/widgets/side_menu.dart'; 
import 'package:intl/intl.dart'; 
import 'package:flutter_project/screens/edit_subject_screen.dart'; 
//
// vvv --- IMPORT THE NEW SCREEN --- vvv
//
import 'package:flutter_project/screens/subject_details_screen.dart';
//
// ^^^ --- IMPORT THE NEW SCREEN --- ^^^
//

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  late Future<List<DocumentSnapshot>> _todaySchedulesFuture;
  String _dayOfWeek = "";
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    _dayOfWeek = _getWeekday(DateTime.now().weekday);
    _todaySchedulesFuture = _fetchTodaySchedule();
  }

  String _getWeekday(int weekday) {
    switch (weekday) {
      case DateTime.monday: return "Mon";
      case DateTime.tuesday: return "Tue";
      case DateTime.wednesday: return "Wed";
      case DateTime.thursday: return "Thu";
      case DateTime.friday: return "Fri";
      case DateTime.saturday: return "Sat";
      case DateTime.sunday: return "Sun";
      default: return "";
    }
  }

  Future<List<DocumentSnapshot>> _fetchTodaySchedule() async {
    if (_currentUser == null) return [];
    QuerySnapshot subjectsSnapshot = await _firestore
        .collection('subjects')
        .where('teacherId', isEqualTo: _currentUser!.uid)
        .get();
    List<Future<QuerySnapshot>> scheduleFutures = [];
    for (var subjectDoc in subjectsSnapshot.docs) {
      scheduleFutures.add(
        _firestore
            .collection('subjects')
            .doc(subjectDoc.id)
            .collection('schedules')
            .where('days', arrayContains: _dayOfWeek)
            .get(),
      );
    }
    List<QuerySnapshot> scheduleSnapshots = await Future.wait(scheduleFutures);
    List<DocumentSnapshot> allSchedules = [];
    for (var snapshot in scheduleSnapshots) {
      allSchedules.addAll(snapshot.docs);
    }
    allSchedules.sort((a, b) {
      String timeA = a.get('startTime');
      String timeB = b.get('startTime');
      return timeA.compareTo(timeB);
    });
    return allSchedules;
  }

  void _showDeleteDialog(String subjectId, String subjectName) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('Delete Subject?'),
          content: Text('Are you sure you want to delete "$subjectName"? This will also delete all its schedules and cannot be undone.'),
          actions: [
            TextButton(
              child: Text('Cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text('Delete'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _deleteSubject(subjectId);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteSubject(String subjectId) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      QuerySnapshot schedules = await _firestore
          .collection('subjects')
          .doc(subjectId)
          .collection('schedules')
          .get();
      WriteBatch batch = _firestore.batch();
      for (var doc in schedules.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      await _firestore.collection('subjects').doc(subjectId).delete();

      if (mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(content: Text('Subject deleted successfully'), backgroundColor: Colors.green),
        );
        setState(() {
          _todaySchedulesFuture = _fetchTodaySchedule();
        });
      }
    } catch (e) {
      if (mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(content: Text('Error deleting subject: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Attendance System"),
      ),
      drawer: const SideMenu(), 
      
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Today's Schedule ($_dayOfWeek)",
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            SizedBox(height: 10),
            _buildTodaySchedule(), 

            SizedBox(height: 30),

            Text(
              "All My Subjects",
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            SizedBox(height: 10),
            _buildMySubjectsList(), 
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => CreateSubjectScreen()),
          );
        },
      ),
    );
  }

  Widget _buildTodaySchedule() {
    return FutureBuilder<List<DocumentSnapshot>>(
      future: _todaySchedulesFuture, 
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Card(
            elevation: 0, color: Colors.grey[100],
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text("Error: ${snapshot.error}"),
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Card(
            elevation: 0, color: Colors.grey[100],
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              child: Text(
                "No lectures scheduled for today.",
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),
            ),
          );
        }
        List<DocumentSnapshot> schedules = snapshot.data!;
        return Card(
          elevation: 0, color: Colors.grey[100],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: schedules.length,
            padding: EdgeInsets.symmetric(vertical: 8),
            itemBuilder: (context, index) {
              final scheduleData = schedules[index].data();
              if (scheduleData == null) return Container();
              final schedule = scheduleData as Map<String, dynamic>;
              String formatTime(String time) {
                try {
                  final HhMm = DateFormat('HH:mm');
                  final hhmma = DateFormat('h:mm a');
                  return hhmma.format(HhMm.parse(time));
                } catch (e) {
                  return time;
                }
              }
              return ListTile(
                leading: Icon(Icons.schedule, color: Colors.blue.shade700),
                title: Text(
                  schedule['subjectName'] ?? 'No Name',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  "${formatTime(schedule['startTime'] ?? '00:00')} - ${formatTime(schedule['endTime'] ?? '00:00')}",
                ),
                trailing: Text(
                  schedule['academicCourse'] ?? '',
                  style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMySubjectsList() {
    if (_currentUser == null) return Center(child: Text("Not logged in."));
    
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('subjects')
          .where('teacherId', isEqualTo: _currentUser!.uid)
          .orderBy('createdAt', descending: true)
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
              padding: const EdgeInsets.all(32.0),
              child: Text(
                "No subjects created yet.",
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            final docData = doc.data();
            if (docData == null) return Container();
            Map<String, dynamic> data = docData as Map<String, dynamic>;

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                title: Text(
                  data['subjectName'] ?? 'No Subject Name',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  "Teacher: ${data['teacherEmail'] ?? 'N/A'}",
                  style: TextStyle(color: Colors.grey[600]),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      data['academicCourse'] ?? '',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: 8),
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert),
                      onSelected: (String value) {
                        if (value == 'edit') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EditSubjectScreen(courseId: doc.id),
                            ),
                          );
                        } else if (value == 'delete') {
                          _showDeleteDialog(doc.id, data['subjectName'] ?? 'this subject');
                        }
                      },
                      itemBuilder: (BuildContext context) {
                        return [
                          PopupMenuItem<String>(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit, color: Colors.blue),
                                SizedBox(width: 10),
                                Text('Edit'),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red),
                                SizedBox(width: 10),
                                Text('Delete'),
                              ],
                            ),
                          ),
                        ];
                      },
                    ),
                  ],
                ),
                //
                // vvv --- THIS IS THE FIX --- vvv
                //
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SubjectDetailsScreen(
                        subjectId: doc.id,
                      ),
                    ),
                  );
                },
                //
                // ^^^ --- END OF FIX --- ^^^
                //
              ),
            );
          },
        );
      },
    );
  }
}