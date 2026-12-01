import 'package:equatable/equatable.dart';

import '../../domain/media_model.dart';

abstract class MediaState extends Equatable
{
  const MediaState();

  @override
  List<Object?> get props => [];
}

class MediaInital extends MediaState
{
  const MediaInital();
}

class MediaLoading extends MediaState
{
  const MediaLoading();
}

class MediaLoaded extends MediaState
{
  final List<MediaModel> mediaList;
  final bool isUploading;

  const MediaLoaded(this.mediaList,{this.isUploading=false});

  @override
  List<Object?> get props => [mediaList,isUploading];

}

class MediaError extends MediaState
{
  final String message;
  const MediaError(this.message);

  @override
  List<Object?> get props => [message];
}