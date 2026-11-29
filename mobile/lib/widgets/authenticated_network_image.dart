import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../core/network/api_client.dart';

class AuthenticatedNetworkImage extends StatefulWidget {
  final String photoPath;
  final BoxFit fit;
  final ApiClient? apiClient;
  final Widget Function(BuildContext context, VoidCallback retry)? errorBuilder;

  const AuthenticatedNetworkImage({
    super.key,
    required this.photoPath,
    this.fit = BoxFit.cover,
    this.apiClient,
    this.errorBuilder,
  });

  @override
  State<AuthenticatedNetworkImage> createState() => _AuthenticatedNetworkImageState();
}

class _AuthenticatedNetworkImageState extends State<AuthenticatedNetworkImage> {
  late ApiClient _apiClient;
  Uint8List? _bytes;
  bool _isLoading = true;
  bool _hasError = false;
  int _requestGeneration = 0;

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _loadPhoto();
  }

  @override
  void didUpdateWidget(covariant AuthenticatedNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.apiClient != oldWidget.apiClient) {
      _apiClient = widget.apiClient ?? ApiClient();
    }
    if (widget.photoPath != oldWidget.photoPath ||
        widget.apiClient != oldWidget.apiClient) {
      _loadPhoto();
    }
  }

  Future<void> _loadPhoto() async {
    final generation = ++_requestGeneration;
    setState(() {
      _isLoading = true;
      _hasError = false;
      _bytes = null;
    });

    try {
      final data = await _apiClient.fetchPhotoBytes(widget.photoPath);
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _bytes = data;
        _isLoading = false;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _bytes = null;
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_hasError || _bytes == null) {
      if (widget.errorBuilder != null) {
        return widget.errorBuilder!(context, _loadPhoto);
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.broken_image_rounded, color: Colors.white54, size: 28),
              const SizedBox(height: 4),
              const Text(
                'Photo unavailable',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: Colors.white70),
              ),
              TextButton.icon(
                onPressed: _loadPhoto,
                icon: const Icon(Icons.refresh, size: 14, color: Colors.white),
                label: const Text(
                  'Retry',
                  style: TextStyle(fontSize: 11, color: Colors.white),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Image.memory(
      _bytes!,
      fit: widget.fit,
      gaplessPlayback: true,
    );
  }
}
