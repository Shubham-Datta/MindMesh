extension StringParsing on String {
  List<String> commaSeparatedToList() {
    return split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  String normalized() => trim().toLowerCase();
}