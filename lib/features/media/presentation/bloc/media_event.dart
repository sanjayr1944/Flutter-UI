import 'package:equatable/equatable.dart';
import 'package:firebase_app/features/media/domain/media_model.dart';
import 'package:image_picker/image_picker.dart';

abstract class MediaEvent extends Equatable
{
  const MediaEvent();

  @override
  List<Object?> get props => [];
}

class LoadMediaSubscription extends MediaEvent
{
  const LoadMediaSubscription();

}

class MediaUpdated extends MediaEvent
{
  final List<MediaModel> mediaList;
  const MediaUpdated(this.mediaList);


  @override
  List<Object?> get props => [mediaList];
}

class UploadedMediaRequest extends MediaEvent
{
  final XFile file;
  final String title;
  final String adminEmail;

  const UploadedMediaRequest({required this.file, required this.title, required this.adminEmail});

  @override
  List<Object?> get props => [file.path, title, adminEmail];
}
class DeletedMediaRequest extends MediaEvent
{
  final String id;
  final String storagePath;

  const DeletedMediaRequest({required this.id, required this.storagePath});

  @override
  List<Object?> get props => [id,storagePath];
}