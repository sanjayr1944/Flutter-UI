import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_app/features/media/presentation/bloc/media_bloc.dart';
import 'package:firebase_app/features/media/presentation/bloc/media_event.dart';
import 'package:firebase_app/features/media/presentation/bloc/media_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_event.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/media/presentation/widgets/upload_media_sheet.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    final adminEmail = authState is AuthAuthenticated
        ? authState.user.email
        : "Admin";

    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Media Manager"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () =>
                context.read<AuthBloc>().add(const AuthLogoutRequest()),
          ),
        ],
      ),
      body: BlocConsumer<MediaBloc, MediaState>(
        listener: (context, state) {
          if (state is MediaError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.message,
                  style: TextStyle(color: Colors.white),
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is MediaLoading || state is MediaInital) {
            return Center(child: CircularProgressIndicator());
          }

          if (state is MediaLoaded) {
            if (state.mediaList.isEmpty) {
              return Center(
                child: Text("No media uploaded yet. Tap + to add!"),
              );
            }
            return Column(
              children: [
                if (state.isUploading) LinearProgressIndicator(),
                Expanded(
                  child: GridView.builder(
                    padding: EdgeInsets.all(12),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: .75,
                    ),
                    itemCount: state.mediaList.length,
                    itemBuilder: (context, index) {
                      final item = state.mediaList[index];
                      return Card(
                        clipBehavior: Clip.hardEdge,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: item.mediaUrl.isEmpty
                                  ? const Icon(Icons.broken_image)
                                  : CachedNetworkImage(
                                      imageUrl: item.mediaUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) =>
                                          const Center(child: CircularProgressIndicator()),
                                      errorWidget: (context, url, error) {
                                        debugPrint('Image load failed ($url): $error');
                                        return const Icon(Icons.error);
                                      },
                                    ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: Row(
                                children: [
                                  Expanded(child: Text(item.title)),
                                  IconButton(
                                    onPressed: () {
                                      context.read<MediaBloc>().add(
                                        DeletedMediaRequest(
                                          id: item.id,
                                          storagePath: item.storagePath,
                                        ),
                                      );
                                    },
                                    icon: Icon(Icons.delete, color: Colors.red),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          }
          return SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: Icon(Icons.add),
        label: Text("Upload Media"),
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (context) {
              return UploadMediaSheet(adminEmail: adminEmail);
            },
          );
        },
    )
    );
  }
}
