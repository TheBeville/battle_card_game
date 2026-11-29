class CardData {
  final String title;
  final String imagePath;
  final bool isUnitCard;
  final int? attackPower;
  final bool isFullSize;
  final CardType type;
  final String description;

  const CardData({
    required this.title,
    required this.imagePath,
    required this.isUnitCard,
    required this.attackPower,
    this.isFullSize = false,
    required this.type,
    required this.description,
  });
}

enum CardType {
  close,
  medium,
  siege,
  ability,
}
