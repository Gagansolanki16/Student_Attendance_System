import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_project/widgets/side_menu.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'dart:async'; 

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isUploading = false;

  User? _user;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted) {
        setState(() {
          _user = user;
        });
      }
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _showChangeNameDialog() async {
    if (_user == null) return; 

    final _nameController = TextEditingController(text: _user!.displayName);
    final scaffoldMessenger = ScaffoldMessenger.of(context); 

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Change Full Name"),
          content: TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: "New Full Name",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_nameController.text.trim().isNotEmpty) {
                  try {
                    await _user!.updateDisplayName(_nameController.text.trim());
                    await _user!.reload();
                    _user = FirebaseAuth.instance.currentUser; 

                    Navigator.pop(dialogContext);
                    
                    if (mounted) { 
                      setState(() {});
                      scaffoldMessenger.showSnackBar(
                        SnackBar(content: Text("Name updated successfully!"), backgroundColor: Colors.green)
                      );
                    }
                  } on FirebaseAuthException catch (e) {
                    Navigator.pop(dialogContext);
                    if (mounted) { 
                      scaffoldMessenger.showSnackBar(
                        SnackBar(content: Text("Error: ${e.message}"), backgroundColor: Colors.red)
                      );
                    }
                  }
                }
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }
  
  //
  // vvv --- THIS FUNCTION IS NOW 100% FIXED --- vvv
  //
  Future<void> _changeProfilePicture() async {
    if (_user == null) return;

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    // Set loading state
    setState(() {
      _isUploading = true;
    });

    try {
      final ImagePicker _picker = ImagePicker();

      // 1. Await user to pick image
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 50,
        maxWidth: 600,
      );

      // 2. Check if we are still on the screen
      if (!mounted) return; 

      if (image == null) {
        // User cancelled, stop loading
        setState(() { _isUploading = false; }); 
        return; 
      }

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_pictures/${_user!.uid}/profile.jpg'); 

      // 3. Await the upload
      if (kIsWeb) {
        Uint8List bytes = await image.readAsBytes();
        await storageRef.putData(bytes);
      } else {
        File file = File(image.path);
        await storageRef.putFile(file);
      }

      if (!mounted) return;

      final String downloadURL = await storageRef.getDownloadURL();
      
      if (!mounted) return;
      
      await _user!.updatePhotoURL(downloadURL); 
      await _user!.reload();
      _user = FirebaseAuth.instance.currentUser; // Update local user

      if (mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(content: Text("Profile picture updated!"), backgroundColor: Colors.green)
        );
        // Set loading to false AFTER success
        setState(() { _isUploading = false; });
      }

    } catch (e) {
      if (mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(content: Text("Failed to update profile picture: $e"), backgroundColor: Colors.red)
        );
        // Set loading to false AFTER error
        setState(() { _isUploading = false; });
      }
    } 
    // The 'finally' block has been removed to prevent the crash.
  }
  //
  // ^^^ --- THIS FUNCTION IS NOW 100% FIXED --- ^^^
  //

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Profile")),
        drawer: const SideMenu(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    
    String displayName = _user!.displayName ?? "Your Name";
    String email = _user!.email ?? "your.email@example.com";
    String? photoURL = _user!.photoURL;

    return Scaffold(
      drawer: const SideMenu(),
      appBar: AppBar(
        title: const Text("Profile"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // User Info Card
          Card(
            elevation: 2.0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.grey.shade200,
                    backgroundImage: photoURL != null
                        ? NetworkImage(photoURL)
                        : null,
                    child: _isUploading
                        ? const CircularProgressIndicator()
                        : (photoURL == null
                            ? const Icon(Icons.person, size: 30)
                            : null),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // "My Account" Header
          Text(
            "My Account",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),

          // Options Card
          Card(
            elevation: 2.0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.image_outlined),
                  title: const Text("Change Profile Picture"),
                  subtitle: const Text("You can change your profile picture"),
                  trailing: _isUploading 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator()) 
                    : const Icon(Icons.chevron_right),
                  onTap: _isUploading ? null : _changeProfilePicture,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text("Change Full Name"),
                  subtitle: const Text("You can change your full name"),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showChangeNameDialog,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}