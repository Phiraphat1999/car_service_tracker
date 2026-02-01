enum PackBadgeType { recommended, popular, pro }

class CarPack {
  final String key;
  final String name;
  final String assetPath;
  final List<PackBadgeType> badges;

  const CarPack({
    required this.key,
    required this.name,
    required this.assetPath,
    this.badges = const [],
  });
}

class PackRegistry {
  static const packs = <CarPack>[
    CarPack(
      key: 'mazda2_diesel_2017',
      name: 'Mazda 2 ดีเซล 2017',
      assetPath: 'assets/templates/mazda2_diesel_2017.json',
      badges: [PackBadgeType.recommended, PackBadgeType.popular],
    ),
    // ตัวอย่าง pack ที่เป็น Pro ในอนาคต:
    // CarPack(key:'obd_pro_pack', name:'OBD2 Pro Pack', assetPath:'assets/templates/obd_pro_pack.json', badges:[PackBadgeType.pro]),
  ];

  static CarPack get defaultPack => packs.first;
  static CarPack byKey(String key) =>
      packs.firstWhere((p) => p.key == key, orElse: () => defaultPack);
}

extension CarPackX on CarPack {
  bool get isPro => badges.contains(PackBadgeType.pro);
}
