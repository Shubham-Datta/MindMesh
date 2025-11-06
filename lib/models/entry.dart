import 'dart:convert';

class Entry {
  Entry({
    required this.id,
    required this.title,
    required this.content,
    List<String>? tags,
    List<String>? links,
  })  : tags = tags ?? <String>[],
        links = links ?? <String>[];

  final String id;
  String title;
  String content;
  List<String> tags;
  List<String> links;

  factory Entry.fromJson(Map<String, dynamic> json) {
    return Entry(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? '',
      content: (json['content'] as String?) ?? '',
      tags: (json['tags'] as List?)?.map((e) => e.toString()).toList() ?? <String>[],
      links: (json['links'] as List?)?.map((e) => e.toString()).toList() ?? <String>[],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'tags': tags,
        'links': links,
      };

  Entry copyWith({String? title, String? content, List<String>? tags, List<String>? links}) {
    return Entry(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      tags: tags ?? List<String>.from(this.tags),
      links: links ?? List<String>.from(this.links),
    );
  }

  String get snippet {
    final text = content.trim();
    if (text.isEmpty) return '';
    const maxLen = 140;
    final clean = text.replaceAll(RegExp(r'\s+'), ' ');
    return clean.length <= maxLen ? clean : '${clean.substring(0, maxLen)}…';
  }

  @override
  String toString() => jsonEncode(toJson());
}