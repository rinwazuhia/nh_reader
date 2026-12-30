import '../constants/api_constants.dart';

class CdnManager {
  List<String> _imageServers;
  List<String> _thumbServers;

  CdnManager({
    List<String>? imageServers,
    List<String>? thumbServers,
  })  : _imageServers = List<String>.from(
          (imageServers != null && imageServers.isNotEmpty)
              ? imageServers
              : ApiConstants.defaultImageServers,
        ),
        _thumbServers = List<String>.from(
          (thumbServers != null && thumbServers.isNotEmpty)
              ? thumbServers
              : ApiConstants.defaultThumbServers,
        );

  List<String> get imageServers => List.unmodifiable(_imageServers);
  List<String> get thumbServers => List.unmodifiable(_thumbServers);

  void updateServers({
    List<String>? imageServers,
    List<String>? thumbServers,
  }) {
    if (imageServers != null && imageServers.isNotEmpty) {
      _imageServers = imageServers
          .map((e) => e.endsWith('/') ? e.substring(0, e.length - 1) : e)
          .toList();
    }
    if (thumbServers != null && thumbServers.isNotEmpty) {
      _thumbServers = thumbServers
          .map((e) => e.endsWith('/') ? e.substring(0, e.length - 1) : e)
          .toList();
    }
  }

  String _cleanPath(String path) {
    final trimmed = path.trim();
    if (trimmed.startsWith('/')) {
      return trimmed.substring(1);
    }
    return trimmed;
  }

  String thumbUrl(String path, {int serverIndex = 0}) {
    if (path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final servers = _thumbServers;
    final idx = ((serverIndex % servers.length) + servers.length) % servers.length;
    return '${servers[idx]}/${_cleanPath(path)}';
  }

  String imageUrl(String path, {int serverIndex = 0}) {
    if (path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final servers = _imageServers;
    final idx = ((serverIndex % servers.length) + servers.length) % servers.length;
    return '${servers[idx]}/${_cleanPath(path)}';
  }

  List<String> thumbCandidates(String path, {int preferredIndex = 0}) {
    if (path.isEmpty) return const [];
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return [path];
    }
    final clean = _cleanPath(path);
    final len = _thumbServers.length;
    return List.generate(len, (i) {
      final idx = (((preferredIndex + i) % len) + len) % len;
      return '${_thumbServers[idx]}/$clean';
    });
  }

  List<String> imageCandidates(String path, {int preferredIndex = 0}) {
    if (path.isEmpty) return const [];
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return [path];
    }
    final clean = _cleanPath(path);
    final len = _imageServers.length;
    return List.generate(len, (i) {
      final idx = (((preferredIndex + i) % len) + len) % len;
      return '${_imageServers[idx]}/$clean';
    });
  }

  String avatarUrl(String url, {int serverIndex = 0}) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('//')) {
      return 'https:$trimmed';
    }
    return imageUrl(trimmed, serverIndex: serverIndex);
  }

  List<String> avatarCandidates(String url, {int preferredIndex = 0}) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return [trimmed];
    }
    if (trimmed.startsWith('//')) {
      return ['https:$trimmed'];
    }
    return imageCandidates(trimmed, preferredIndex: preferredIndex);
  }
}
