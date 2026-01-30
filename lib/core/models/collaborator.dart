class Collaborator {
  String firstName;
  String lastName;
  String email;
  String permission;
  Collaborator(
      {required this.firstName,
      required this.lastName,
      required this.email,
      required this.permission});
  Map<String, dynamic> toMap() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'permission': permission
    };
  }

  factory Collaborator.fromMap(Map<String, dynamic> map) {
    return Collaborator(
      firstName: map['first_name'],
      lastName: map['last_name'],
      email: map['email'],
      permission: map['permission'],
    );
  }
}
