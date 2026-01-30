class ContactModel {
  final String id;
  final String firstName;
  final String lastName;
  final String? avatarUrl;
  // final String firstName;
  // final String lastName;
  // final String avatarUrl;
  // final String nick;
  ContactModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.avatarUrl,
  });
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ContactModel) return false;
    return id == other.id;
  }

  @override
  int get hashCode => id.hashCode;

  factory ContactModel.fromMap(Map map, String id) {
    return ContactModel(
      id: id,
      firstName: map['user']['first_name'],
      lastName: map['user']['last_name'],
      avatarUrl: map['user']['avatar_url'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'first_name': firstName,
      'last_name': lastName,
      'avatar_url': avatarUrl ?? ' ',
    };
  }
}
