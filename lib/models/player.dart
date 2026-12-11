/// Points, streak and sprites, as the server reports them.
class PlayerProfile {
  final int points;
  final int lifetimePoints;
  final int streak;
  final String activeSprite;
  final List<String> ownedSprites;

  const PlayerProfile({
    this.points = 0,
    this.lifetimePoints = 0,
    this.streak = 0,
    this.activeSprite = 'student',
    this.ownedSprites = const ['student'],
  });

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
    points: json['points'] as int? ?? 0,
    lifetimePoints: json['lifetime_points'] as int? ?? 0,
    streak: json['streak'] as int? ?? 0,
    activeSprite: json['active_sprite'] as String? ?? 'student',
    ownedSprites: (json['owned_sprites'] as List?)?.cast<String>() ?? const ['student'],
  );
}

class ShopItem {
  final String id;
  final int price;
  final bool owned;

  const ShopItem({required this.id, required this.price, required this.owned});

  factory ShopItem.fromJson(Map<String, dynamic> json) =>
      ShopItem(id: json['id'] as String, price: json['price'] as int, owned: json['owned'] as bool);
}
