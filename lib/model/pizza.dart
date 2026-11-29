// Class model untuk data pizza.
class Pizza {
  int? id;
  String? pizzaName;
  String? description;
  double? price;
  String? imageUrl;
  String? category;

  Pizza({
    this.id,
    this.pizzaName,
    this.description,
    this.price,
    this.imageUrl,
    this.category,
  });

  // Ubah data JSON dari server menjadi objek Pizza.
  factory Pizza.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category']?.toString().trim();
    return Pizza(
      id: int.tryParse(json['id']?.toString() ?? ''),
      pizzaName: json['pizzaName']?.toString(),
      description: json['description']?.toString(),
      price: double.tryParse(json['price']?.toString() ?? ''),
      imageUrl: json['imageUrl']?.toString(),
      category: (rawCategory != null && rawCategory.isNotEmpty)
          ? rawCategory
          : 'Umum',
    );
  }

  // Ubah objek Pizza ke bentuk JSON untuk dikirim ke server.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pizzaName': pizzaName,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'category': category,
    };
  }
}
