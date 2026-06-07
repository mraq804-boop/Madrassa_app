import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class FirebaseStorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  // Pick image from gallery
  Future<File?> pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      print('Error picking image: $e');
      return null;
    }
  }

  // Pick image from camera
  Future<File?> pickImageFromCamera() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      print('Error picking image: $e');
      return null;
    }
  }

  // Upload profile image
  Future<String?> uploadProfileImage(File imageFile, String userId, String type) async {
    try {
      final String fileName = '${type}_$userId.jpg';
      final Reference ref = _storage.ref().child('profiles/$type/$fileName');
      
      final UploadTask uploadTask = ref.putFile(imageFile);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      
      return downloadUrl;
    } catch (e) {
      print('Error uploading profile image: $e');
      return null;
    }
  }

  // Upload mosque image
  Future<String?> uploadMosqueImage(File imageFile, String mosqueId) async {
    try {
      final String fileName = 'mosque_$mosqueId.jpg';
      final Reference ref = _storage.ref().child('mosques/$fileName');
      
      final UploadTask uploadTask = ref.putFile(imageFile);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      
      return downloadUrl;
    } catch (e) {
      print('Error uploading mosque image: $e');
      return null;
    }
  }

  // Delete image
  Future<void> deleteImage(String imageUrl) async {
    try {
      final Reference ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      print('Error deleting image: $e');
    }
  }

  // Upload course poster (web-safe: uses XFile + putData so it works on web
  // and mobile alike, unlike the File-based uploads above).
  Future<String?> uploadCoursePoster(XFile xfile, String courseId) async {
    try {
      final String fileName = '$courseId.jpg';
      final Reference ref = _storage.ref().child('course_posters/$fileName');
      final bytes = await xfile.readAsBytes();
      final UploadTask uploadTask = ref.putData(
        bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final TaskSnapshot snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      print('Error uploading course poster: $e');
      return null;
    }
  }

  /// Pick an image from the gallery and return as an XFile (works on web too).
  Future<XFile?> pickXFileFromGallery() async {
    try {
      return await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
    } catch (e) {
      print('Error picking image (XFile): $e');
      return null;
    }
  }

  // Upload document (PDF, etc.)
  Future<String?> uploadDocument(File documentFile, String folder, String fileName) async {
    try {
      final Reference ref = _storage.ref().child('documents/$folder/$fileName');
      
      final UploadTask uploadTask = ref.putFile(documentFile);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();
      
      return downloadUrl;
    } catch (e) {
      print('Error uploading document: $e');
      return null;
    }
  }
}
