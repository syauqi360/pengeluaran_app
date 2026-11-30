class Label {
  final int? id;
  final String name;
  final int color;

  Label({this.id, required this.name, required this.color});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
    };
  }

  factory Label.fromMap(Map<String, dynamic> map) {
    return Label(
      id: map['id'] as int?,
      name: map['name'] as String,
      color: map['color'] as int,
    );
  }
}