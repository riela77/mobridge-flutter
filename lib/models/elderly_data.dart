class ElderlyData {
  String? name;
  String? id;
  String? password;
  String? elderlyPhone;
  String? role;
  String? faceImagePath;
  String? elderlyBirthday;
  String? uuid;

  ElderlyData({
    this.name,
    this.id,
    this.password,
    this.elderlyPhone,
    this.role,
    this.elderlyBirthday,
    this.uuid,
  });

  ElderlyData copyWith({
    String? name,
    String? id,
    String? password,
    String? elderlyPhone,
    String? uuid,
    String? role, required String faceImagePath,
    String? elderlyBirthday,
  }) {
    return ElderlyData(
      name: name ?? this.name,
      id: id ?? this.id,
      password: password ?? this.password,
      elderlyPhone: elderlyPhone ?? this.elderlyPhone,
      role: role ?? this.role,
      uuid: uuid ?? this.uuid,
    );
  }
}
