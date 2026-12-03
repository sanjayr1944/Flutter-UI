import 'dart:async';

import 'package:firebase_app/features/media/data/media_repo.dart';
import 'package:firebase_app/features/media/domain/media_model.dart';
import 'package:firebase_app/features/media/presentation/bloc/media_event.dart';
import 'package:firebase_app/features/media/presentation/bloc/media_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MediaBloc extends Bloc<MediaEvent,MediaState>
{
  final MediaRepo mediaRepo;
  StreamSubscription? _mediaSubscription;
  
  MediaBloc(this.mediaRepo) : super(MediaInital())
  {
    on<LoadMediaSubscription>(_onLoadSubscription);
    on<MediaUpdated>(_onMediaListUpdated);
    on<UploadedMediaRequest>(_onUploadMedia);
    on<DeletedMediaRequest>(_onDeleteMedia);
  }




  Future<void> _onLoadSubscription(
      LoadMediaSubscription event,
      Emitter <MediaState> emit,) async
  {
    emit(MediaLoading());
    await _mediaSubscription?.cancel();
    _mediaSubscription = mediaRepo.getMediaStream().
    listen((list)=> add(MediaUpdated(list)));
  }

  void _onMediaListUpdated(
      MediaUpdated event,
      Emitter<MediaState> emit
      )
  {
    emit(MediaLoaded(event.mediaList));
  }


  Future<void> _onUploadMedia
      (
      UploadedMediaRequest event,
      Emitter<MediaState>emit
      )
  async {
    final currentList = state is MediaLoaded ? (state as MediaLoaded).mediaList : <MediaModel>[];
    emit(MediaLoaded(currentList,isUploading: true));
    
    try {
      await mediaRepo.uploadMedia(
        file: event.file,
        title: event.title,
        updatedBy: event.adminEmail,
      );
    } catch (e) {
      emit(MediaError("Failed to upload media: $e"));
      emit(MediaLoaded(currentList, isUploading: false));
    }
  }

  Future<void> _onDeleteMedia(
    DeletedMediaRequest event,
    Emitter<MediaState> emit,
  ) async {
    final wasLoaded = state is MediaLoaded;
    final currentList =
        wasLoaded ? (state as MediaLoaded).mediaList : <MediaModel>[];
    try {
      await mediaRepo.deleteMedia(id: event.id, storagePath: event.storagePath);
    } catch (e) {
      emit(MediaError("Failed to delete media: $e"));
      if (wasLoaded) {
        emit(MediaLoaded(currentList));
      }
    }
  }

  @override
  Future<void> close() {
    _mediaSubscription?.cancel();
    return super.close();
  }
}