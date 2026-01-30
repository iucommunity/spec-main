class TaskModel {
  String name;
  bool isDone;
  TaskModel(
      {required this.name,
      required this.isDone});
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'is_done': isDone
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
        name: map['name'],
        isDone: map['is_done']);
  }
}
