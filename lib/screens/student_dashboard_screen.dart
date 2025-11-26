import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_project/screens/join_subject_screen.dart'; 
import 'package:flutter_project/widgets/side_menu.dart'; 
import 'package:intl/intl.dart';
import 'package:flutter_project/screens/student_subject_details_screen.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({Key? key}) : super(key: key);

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance; 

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

  Future<List<DocumentSnapshot>> _fetchTodaySchedule(User user, String dayOfWeek) async {
    QuerySnapshot joinedSubjectsSnapshot = await _firestore
        .collection('students')
        .doc(user.uid)
        .collection('mySubjects')
        .get();

    List<Future<QuerySnapshot>> scheduleFutures = [];

    for (var doc in joinedSubjectsSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>?;
      if (data != null && data.containsKey('originalSubjectId')) {
        String originalSubjectId = data['originalSubjectId'];
        scheduleFutures.add(
          _firestore
              .collection('subjects')
              .doc(originalSubjectId)
              .collection('schedules')
              .where('days', arrayContains: dayOfWeek)
              .get(),
        );
      }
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

  //
  // vvv --- THIS FUNCTION IS NOW FIXED --- vvv
  //
  Future<void> _unenrollSubject(String subjectId, String subjectName) async {
    User? currentUser = _auth.currentUser;
    if (currentUser == null) return;

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final bool isMounted = mounted; 

    try {
      // --- THIS IS THE FIX ---
      // We use a Batch Write to delete from two places at once
      WriteBatch batch = _firestore.batch();

      // 1. Get ref to the student's private copy and delete it
      final studentSubjectRef = _firestore
          .collection('students')
          .doc(currentUser.uid)
          .collection('mySubjects')
          .doc(subjectId);
      batch.delete(studentSubjectRef);

      // 2. Get ref to the teacher's public list and delete the student
      final teacherEnrollmentRef = _firestore
          .collection('subjects')
          .doc(subjectId)
          .collection('enrolledStudents')
          .doc(currentUser.uid); // The student's UID
      batch.delete(teacherEnrollmentRef);
      
      // 3. Commit both deletes
      await batch.commit();
      // --- END OF FIX ---

      if (!isMounted) return; 

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Unenrolled from $subjectName'),
          backgroundColor: Colors.green,
        ),
      );
      
      setState(() {}); 
      
    } catch (e) {
      if (!isMounted) return; 
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Error unenrolling: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showUnenrollDialog(String subjectId, String subjectName) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Unenroll?'),
          content: Text('Are you sure you want to unenroll from "$subjectName"?'),
          actions: [
            TextButton(
              child: Text('Cancel'),
              onPressed: () => Navigator.pop(dialogContext),
            ),
            TextButton(
              child: Text('Unenroll'),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(dialogContext);
                _unenrollSubject(subjectId, subjectName);
              },
            ),
          ],
        );
      },
    );
  }
  //
  // ^^^ --- THIS FUNCTION IS NOW FIXED --- ^^^
  //


  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!authSnapshot.hasData || authSnapshot.data == null) {
          return Scaffold(
            body: Center(child: Text("Error: Not logged in.")),
          );
        }

        final User user = authSnapshot.data!;
        final String dayOfWeek = _getWeekday(DateTime.now().weekday);

        return Scaffold(
          appBar: AppBar(
            title: Text("Attendance System"),
            actions: [], 
          ),
          drawer: const SideMenu(), 
          
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Today's Schedule ($dayOfWeek)",
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                SizedBox(height: 10),
                _buildTodaySchedule(user, dayOfWeek), 

                SizedBox(height: 30),

                Text(
                  "All My Subjects",
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                SizedBox(height: 10),
                _buildMySubjectsList(user), 
              ],
            ),
          ),

          floatingActionButton: FloatingActionButton(
            child: Icon(Icons.add),
            onPressed: () async { 
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => JoinSubjectScreen()),
              );
              if (mounted) {
                setState(() {});
              }
            },
          ),
        );
      },
    );
  }

  Widget _buildTodaySchedule(User user, String dayOfWeek) {
    return FutureBuilder<List<DocumentSnapshot>>(
      future: _fetchTodaySchedule(user, dayOfWeek), 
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

  Widget _buildMySubjectsList(User user) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('students')
          .doc(user.uid) 
          .collection('mySubjects') 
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
                "No subjects joined yet.",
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
            var joinedSubjectDoc = snapshot.data!.docs[index];
            String originalSubjectId = joinedSubjectDoc.id;

            return StreamBuilder<DocumentSnapshot>(
              stream: _firestore.collection('subjects').doc(originalSubjectId).snapshots(),
              builder: (context, subjectSnapshot) {
                
                if (!subjectSnapshot.hasData) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(title: Text('Loading subject...')),
                  );
                }
                
                if (!subjectSnapshot.data!.exists) {
                  return Container(); 
                }

                final data = subjectSnapshot.data!.data() as Map<String, dynamic>;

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
                            if (value == 'unenroll') {
                              _showUnenrollDialog(originalSubjectId, data['subjectName'] ?? 'this subject');
                            }
                          },
                          itemBuilder: (BuildContext context) {
                            return [
                              PopupMenuItem<String>(
                                value: 'unenroll',
                                child: Row(
                                  children: [
                                    Icon(Icons.remove_circle_outline, color: Colors.red),
                                    SizedBox(width: 10),
                                    Text('Unenroll'),
                                  ],
                                ),
                              ),
                            ];
                          },
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => StudentSubjectDetailsScreen(
                            subjectId: originalSubjectId,
                            subjectName: data['subjectName'] ?? 'Subject',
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
      },
    );
  }
}