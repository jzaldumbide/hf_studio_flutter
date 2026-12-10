/// Metadata for a public model fetched from the Hugging Face Hub REST API.
class HfHubModel {
  const HfHubModel({
    required this.id,
    this.pipelineTag,
    this.downloads = 0,
    this.likes = 0,
  });

  final String id;
  final String? pipelineTag;
  final int downloads;
  final int likes;

  factory HfHubModel.fromJson(Map<String, dynamic> json) {
    return HfHubModel(
      id: (json['id'] as String?) ?? (json['modelId'] as String?) ?? '',
      pipelineTag: json['pipeline_tag'] as String?,
      downloads: (json['downloads'] as num?)?.toInt() ?? 0,
      likes: (json['likes'] as num?)?.toInt() ?? 0,
    );
  }

  String get formattedDownloads {
    if (downloads >= 1000000) {
      return '${(downloads / 1000000).toStringAsFixed(1)}M';
    }
    if (downloads >= 1000) {
      return '${(downloads / 1000).toStringAsFixed(1)}k';
    }
    return '$downloads';
  }
}
