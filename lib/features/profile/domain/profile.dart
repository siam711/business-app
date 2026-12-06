class Profile {
  const Profile({required this.fullName, required this.phone});
  final String fullName;
  final String phone;
}

abstract interface class ProfileRepository {
  /// বর্তমান ব্যবহারকারীর প্রোফাইল; না থাকলে null।
  Future<Profile?> fetchMine();
}
