/// A ranked tier and division, e.g. Gold II (see backend/ranked.py).
class RankInfo {
  final String tier; // bronze, silver, gold, platinum, diamond, master
  final int division; // 3 (lowest) to 1; 0 for master
  final String name;
  final int floor;
  final int? nextAt;

  const RankInfo({required this.tier, required this.division, required this.name, required this.floor, this.nextAt});

  static const start = RankInfo(tier: 'bronze', division: 3, name: 'Bronze III', floor: 0, nextAt: 100);

  factory RankInfo.fromJson(Map<String, dynamic>? json) => json == null
      ? start
      : RankInfo(
          tier: json['tier'] as String,
          division: json['division'] as int,
          name: json['name'] as String,
          floor: json['floor'] as int,
          nextAt: json['next_at'] as int?,
        );

  /// How far through this division a rating is, 0-1 (1 for master).
  double progress(int rating) => nextAt == null ? 1 : ((rating - floor) / (nextAt! - floor)).clamp(0.0, 1.0);
}

/// How a finished study session moved the rating.
class RatingChange {
  final int before;
  final int after;
  final int delta;
  final RankInfo rankBefore;
  final RankInfo rankAfter;
  final bool rankedUp;
  final List<String> unlockedSprites;

  const RatingChange({
    required this.before,
    required this.after,
    required this.delta,
    required this.rankBefore,
    required this.rankAfter,
    this.rankedUp = false,
    this.unlockedSprites = const [],
  });

  bool get rankedDown => after < before && rankAfter.name != rankBefore.name;

  factory RatingChange.fromJson(Map<String, dynamic> json) => RatingChange(
    before: json['before'] as int,
    after: json['after'] as int,
    delta: json['delta'] as int,
    rankBefore: RankInfo.fromJson(json['rank_before'] as Map<String, dynamic>?),
    rankAfter: RankInfo.fromJson(json['rank_after'] as Map<String, dynamic>?),
    rankedUp: json['ranked_up'] as bool? ?? false,
    unlockedSprites: (json['unlocked_sprites'] as List?)?.cast<String>() ?? const [],
  );
}

/// Points, streak, rank and sprites, as the server reports them.
class PlayerProfile {
  final int points;
  final int lifetimePoints;
  final int streak;
  final String activeSprite;
  final List<String> ownedSprites;
  final int rating;
  final int peakRating;
  final RankInfo rank;

  const PlayerProfile({
    this.points = 0,
    this.lifetimePoints = 0,
    this.streak = 0,
    this.activeSprite = 'student',
    this.ownedSprites = const ['student'],
    this.rating = 0,
    this.peakRating = 0,
    this.rank = RankInfo.start,
  });

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
    points: json['points'] as int? ?? 0,
    lifetimePoints: json['lifetime_points'] as int? ?? 0,
    streak: json['streak'] as int? ?? 0,
    activeSprite: json['active_sprite'] as String? ?? 'student',
    ownedSprites: (json['owned_sprites'] as List?)?.cast<String>() ?? const ['student'],
    rating: json['rating'] as int? ?? 0,
    peakRating: json['peak_rating'] as int? ?? 0,
    rank: RankInfo.fromJson(json['rank'] as Map<String, dynamic>?),
  );
}

class ShopItem {
  final String id;

  /// Null for a sprite that reaching [rank] unlocks instead of buying.
  final int? price;
  final bool owned;
  final String? rank;

  const ShopItem({required this.id, required this.price, required this.owned, this.rank});

  factory ShopItem.fromJson(Map<String, dynamic> json) => ShopItem(
    id: json['id'] as String,
    price: json['price'] as int?,
    owned: json['owned'] as bool,
    rank: json['rank'] as String?,
  );
}
