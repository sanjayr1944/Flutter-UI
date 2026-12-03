import 'dart:typed_data';

import 'package:firebase_app/features/media/presentation/bloc/media_bloc.dart';
import 'package:firebase_app/features/media/presentation/bloc/media_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

class UploadMediaSheet extends StatefulWidget {
  final String adminEmail;
  const UploadMediaSheet({super.key, required this.adminEmail});

  @override
  State<UploadMediaSheet> createState() => _UploadMediaSheetState();
}

class _UploadMediaSheetState extends State<UploadMediaSheet> {
  final _titleController = TextEditingController();
  final _picker = ImagePicker();
  XFile? _selectedImage;
  Uint8List? _imageBytes;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _selectedImage = picked;
      _imageBytes = bytes;
    });
  }

  void _submit() {
    if (_selectedImage == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Please Select a Image First!")));
      return;
    }
    final title = _titleController.text.trim().isEmpty
        ? "Untitled"
        : _titleController.text.trim();

    context.read<MediaBloc>().add(
      UploadedMediaRequest(
        file: _selectedImage!,
        title: title,
        adminEmail: widget.adminEmail,
      ),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            const Text(
              "Upload Media",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: "Caption / Title",
                hintText: "Enter a title for this photo",
              ),
            ),
            const SizedBox(height: 16),
            //IMAGE PREVIEW
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: _imageBytes != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black54,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              setState(() {
                                _selectedImage = null;
                                _imageBytes = null;
                              });
                            },
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.image_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: .center,
                          children: [
                            //Gallery
                            TextButton.icon(
                              onPressed: () => _pickImage(ImageSource.gallery),
                              icon: Icon(Icons.photo_library),
                              label: Text("GALLERY"),
                            ),

                            SizedBox(width: 12),
                            //Camera
                            TextButton.icon(
                              onPressed: () => _pickImage(ImageSource.camera),
                              icon: Icon(Icons.camera_alt),
                              label: Text("CAMERA"),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
            SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _submit,
              icon: Icon(Icons.cloud_upload),
              label: Text("Upload to Firebase"),
            ),
          ],
        ),
      ),
    );
  }
}
