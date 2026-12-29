class PlanModel {
  final String id;
  final String name;
  final double price;
  final int duration;
  final List<String> features;
  final bool isActive;
  final String platform;
  final String productId;

  PlanModel({
    required this.id,
    required this.name,
    required this.price,
    required this.duration,
    required this.features,
    required this.isActive,
    required this.platform,
    required this.productId,
  });

  factory PlanModel.fromJson(Map<String, dynamic> json) {
    return PlanModel(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      duration: json['duration'] ?? 0,
      features: List<String>.from(json['features'] ?? []),
      isActive: json['isActive'] ?? false,
      platform: json['platform'] ?? 'hinge',
      productId: json['iosProductId'] ?? json['productId'] ?? json['_id'] ?? '',
    );
  }

  PlanModel copyWith({
    String? name,
    double? price,
    String? productId,
  }) {
    return PlanModel(
      id: id,
      name: name ?? this.name,
      price: price ?? this.price,
      duration: duration,
      features: features,
      isActive: isActive,
      platform: platform,
      productId: productId ?? this.productId,
    );
  }
}
