import 'dart:io';
import 'package:flutter/material.dart';
class UploadMediaSheet extends StatefulWidget {
  final String adminEmail;
  const UploadMediaSheet({super.key, required this.adminEmail,});

  @override
  State<UploadMediaSheet> createState() => _UploadMediaSheetState();
}

class _UploadMediaSheetState extends State<UploadMediaSheet> {


  final _titleController = TextEditingController();
  final _picker = ImagePicker();
  File? _selectedImage;


  Future<void> _pickImage(ImageSource source) async
  {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if(picked != null)
    {
      setState(() {
        _selectedImage = File(picked.path);
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Padding(padding: ,);
  }
}
