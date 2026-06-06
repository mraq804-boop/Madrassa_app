class Mosque {
  final String id;
  final String name;
  final String established;
  final String address;
  final String area;
  final List<String> foundingMembers;
  final List<String> departments;
  final String? imageUrl;

  Mosque({
    required this.id,
    required this.name,
    required this.established,
    required this.address,
    required this.area,
    required this.foundingMembers,
    required this.departments,
    this.imageUrl,
  });
}
