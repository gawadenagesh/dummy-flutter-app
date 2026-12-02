class Task {
  final int? id;
  final String title;
  final bool done;

  const Task({this.id, required this.title, this.done = false});

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'done': done ? 1 : 0,
      };

  factory Task.fromMap(Map<String, Object?> map) => Task(
        id: map['id'] as int?,
        title: map['title'] as String,
        done: (map['done'] as int) == 1,
      );

  Task copyWith({String? title, bool? done}) => Task(
        id: id,
        title: title ?? this.title,
        done: done ?? this.done,
      );
}
