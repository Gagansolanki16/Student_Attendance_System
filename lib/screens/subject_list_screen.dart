// lib/screens/subject_list_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_project/screens/edit_subject_screen.dart';

class SubjectListScreen extends StatelessWidget {
  const SubjectListScreen({Key? key}) : super(key: key);

  // (The _deleteCourse function is unchanged)
  Future<void> _deleteCourse(BuildContext context, String courseId) async {
    // ... ...
     final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    bool? confirmDelete = await showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Delete'),
          content: const Text(
              'Are you sure you want to delete this subject? This action cannot be undone.'),
          actions: [
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
            ),
            TextButton(
              child: const Text('Delete'),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
            ),
          ],
        );
      },
    );

    if (confirmDelete == true) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('courses')
            .doc(courseId)
            .delete();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Subject deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete subject: $e')),
        );
      }
    }
  }

  // (The build method is unchanged)
  @override
  Widget build(BuildContext context) {
    // ... (your existing build code) ...
        final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Center(child: Text("Error: No user logged in."));
    }

    final List<String> dayLookup = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final String todayString = dayLookup[DateTime.now().weekday - 1];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            "Today's Schedule ($todayString)",
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        _buildTodaySchedule(context, currentUser.uid, todayString),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text(
            "All My Subjects",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: _buildAllCoursesList(currentUser.uid),
        ),
      ],
    );
  }

  // (The _buildTodaySchedule method is unchanged)
  Widget _buildTodaySchedule(
      BuildContext context, String uid, String todayString) {
    // ... (your existing code for this function) ...
        final Stream<QuerySnapshot> todayStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('courses')
        .where('daysOfWeek', arrayContains: todayString)
        .orderBy('startTime')
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: todayStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          print("Error loading schedule: ${snapshot.error}");
          return Card(
            elevation: 2,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            color: Colors.red.shade100,
            child: const ListTile(
              title: Text("Error loading schedule"),
              subtitle: Text(
                "A Firestore index is required. Please check your debug console for a link to create it.",
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Card(
            elevation: 2,
            margin: EdgeInsets.symmetric(horizontal: 16),
            child: ListTile(
              title: Text("No lectures scheduled for today."),
            ),
          );
        }

        final docs = snapshot.data!.docs;
        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: docs.map((doc) {
              return _buildScheduleTile(context, doc);
            }).toList(),
          ),
        );
      },
    );
  }

  // --- 3. WIDGET for Schedule Tiles (UPDATED) ---
  Widget _buildScheduleTile(BuildContext context, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // (formatTime function is unchanged)
    String formatTime(String timeString) {
      try {
        final timeParts = timeString.split(':');
        final time = TimeOfDay(
            hour: int.parse(timeParts[0]), minute: int.parse(timeParts[1]));
        return time.format(context);
      } catch (e) {
        return timeString;
      }
    }

    final String startTime = formatTime(data['startTime'] ?? '00:00');
    final String endTime = formatTime(data['endTime'] ?? '00:00');

    final String subjectName =
        data['subjectName'] ?? data['courseName'] ?? 'Unnamed Subject';

    // --- THIS IS THE NEW LINE ---
    final String academicCourse = data['academicCourse'] ?? '';

    return ListTile(
      leading: const Icon(Icons.schedule_outlined, color: Colors.blue),
      title: Text(
        subjectName,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text("$startTime - $endTime"),
      
      // --- THIS IS THE NEW WIDGET ---
      trailing: Text(
        academicCourse,
        style: const TextStyle(
          fontSize: 14,
          color: Colors.blue,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // (The _buildAllCoursesList method is unchanged)
  Widget _buildAllCoursesList(String uid) {
    // ... (your existing code for this function) ...
        final Stream<QuerySnapshot> coursesStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('courses')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: coursesStream,
      builder: (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'No subjects created yet.',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: snapshot.data!.docs.map((DocumentSnapshot document) {
            Map<String, dynamic> data = document.data()! as Map<String, dynamic>;

            return _buildCourseCard(
              context: context,
              documentId: document.id,
              courseName:
                  data['subjectName'] ?? data['courseName'] ?? 'No Name',
              teacherName: data['teacherEmail'] ?? 'No Teacher',
              academicCourse: data['academicCourse'] ?? '',
            );
          }).toList(),
        );
      },
    );
  }

  // (The _buildCourseCard method is unchanged)
  Widget _buildCourseCard({
    required BuildContext context,
    required String documentId,
    required String courseName,
    required String teacherName,
    required String academicCourse,
  }) {
    // ... (your existing code for this function) ...
        return Card(
      elevation: 4.0,
      margin: const EdgeInsets.only(bottom: 12.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12), // Adjusted padding
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  courseName, // e.g., "Social Science"
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    if (academicCourse.isNotEmpty)
                      Text(
                        academicCourse, // e.g., "MCA"
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.blue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (String value) {
                        if (value == 'edit') {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => EditSubjectScreen(
                                courseId: documentId,
                              ),
                            ),
                          );
                        } else if (value == 'delete') {
                          _deleteCourse(context, documentId);
                        }
                      },
                      itemBuilder: (BuildContext context) =>
                          <PopupMenuEntry<String>>[
                        const PopupMenuItem<String>(
                          value: 'edit',
                          child: ListTile(
                            leading: Icon(Icons.edit),
                            title: Text('Edit'),
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'delete',
                          child: ListTile(
                            leading: Icon(Icons.delete),
                            title: Text('Delete'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "Teacher: $teacherName",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}