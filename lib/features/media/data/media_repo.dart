import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app/features/media/domain/media_model.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class MediaRepo {
  final FirebaseStorage _storage;
  final FirebaseFirestore _firestore;

  MediaRepo({FirebaseStorage? storage, FirebaseFirestore? firestore})
    : _storage = storage ?? FirebaseStorage.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _mediaCollection => _firestore.collection("media");

  // Upload media to Firebase Storage
  Future<void> uploadMedia({
    required XFile file,
    required String title,
    required String updatedBy,
  }) async {
    //1 - GENERATE NAME FOR THE FILE WHICH UPLOADED
    final safeName = file.name.isNotEmpty ? file.name : 'image.jpg';
    final fileName = "${DateTime.now().millisecondsSinceEpoch}_$safeName";
    final storagePath = "media/$fileName";
    final ref = _storage.ref().child(storagePath);

    //2 - Read bytes & Upload with Content Type (works on Web & Mobile)
    final bytes = await file.readAsBytes();
    final contentType = _resolveContentType(file);
    final uploadTask = ref.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );

    final snapShot = await uploadTask;

    //3 - Obtain Download URL

    final downloadUrl = await snapShot.ref.getDownloadURL();

    await _mediaCollection.add({
      "title": title,
      "mediaUrl": downloadUrl,
      "updatedBy": updatedBy,
      "createdAt": FieldValue.serverTimestamp(),
      "storagePath": storagePath,
    });
  }

  String _resolveContentType(XFile file) {
    if (file.mimeType != null && file.mimeType!.isNotEmpty) {
      return file.mimeType!;
    }
    final lower = file.name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  Stream<List<MediaModel>> getMediaStream() {
    return _mediaCollection
        .orderBy("createdAt", descending: true)
        .snapshots()
        .map(
          (snapShot) => snapShot.docs
              .map((doc) => MediaModel.fromFireStore(doc))
              .toList(),
        );
  }
  Future<void> deleteMedia({
    required String id,
    required String storagePath,
  })
  async
  {
    if(storagePath.isNotEmpty)
    {
      try{
        await _storage.ref().child(storagePath).delete();
      }
      catch(_)
      {
      }
    }
    await _mediaCollection.doc(id).delete();
  }
}
