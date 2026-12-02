import 'card_data.dart';

class Deck {
  static const closeCards = [
    Cards.axeman,
    Cards.knight,
    Cards.spear,
    Cards.swordsman,
  ];

  static const rangedCards = [
    Cards.archer,
    Cards.javelin,
    Cards.longbow,
  ];

  static const siegeCards = [
    Cards.balista,
    Cards.catapult,
    Cards.trebuchet,
  ];

  static const abilityCards = [
    Cards.burningProjectile,
    Cards.naptha,
    Cards.scout,
  ];
}

class Cards {
  // CLOSE CARDS
  static const axeman = CardData(
    title: 'Axeman',
    imagePath: 'lib/assets/img/axeman.jpeg',
    isUnitCard: true,
    attackPower: 4,
    type: CardType.close,
    description: 'An axeman with strong melee attack.',
  );

  static const knight = CardData(
    title: 'Knight',
    imagePath: 'lib/assets/img/knight.jpeg',
    isUnitCard: true,
    attackPower: 5,
    type: CardType.close,
    description: 'A heavily armored knight with strong melee attack.',
  );

  static const spear = CardData(
    title: 'Spearman',
    imagePath: 'lib/assets/img/spear.jpeg',
    isUnitCard: true,
    attackPower: 3,
    type: CardType.close,
    description: 'A spearman effective against cavalry units.',
  );

  static const swordsman = CardData(
    title: 'Swordsman',
    imagePath: 'lib/assets/img/swordsman.jpeg',
    isUnitCard: true,
    attackPower: 2,
    type: CardType.close,
    description: 'A swordsman with balanced attack and defense.',
  );

  // RANGED CARDS
  static const longbow = CardData(
    title: 'Longbowman',
    imagePath: 'lib/assets/img/longbow.jpeg',
    isUnitCard: true,
    attackPower: 5,
    type: CardType.medium,
    description: 'A long-range unit with high attack power.',
  );

  static const CardData archer = CardData(
    title: 'Archer',
    imagePath: 'lib/assets/img/archer.jpeg',
    isUnitCard: true,
    attackPower: 4,
    type: CardType.medium,
    description: 'An archer with moderate attack and range.',
  );

  static const CardData javelin = CardData(
    title: 'Javelin Thrower',
    imagePath: 'lib/assets/img/javelin.jpeg',
    isUnitCard: true,
    attackPower: 4,
    type: CardType.medium,
    description: 'A javelin thrower effective against armored units.',
  );

  // SIEGE CARDS
  static const CardData trebuchet = CardData(
    title: 'Trebuchet',
    imagePath: 'lib/assets/img/trebuchet.jpeg',
    isUnitCard: true,
    attackPower: 8,
    type: CardType.siege,
    description: 'A powerful siege weapon with long-range attack.',
  );

  static const CardData catapult = CardData(
    title: 'Catapult',
    imagePath: 'lib/assets/img/catapult.jpeg',
    isUnitCard: true,
    attackPower: 6,
    type: CardType.siege,
    description: 'A catapult that deals area damage to enemies.',
  );

  static const CardData balista = CardData(
    title: 'Balista',
    imagePath: 'lib/assets/img/balista.jpeg',
    isUnitCard: true,
    attackPower: 5,
    type: CardType.siege,
    description: 'A balista that targets enemy units from a distance.',
  );

  // ABILITY CARDS
  static const CardData scout = CardData(
    title: 'scout',
    imagePath: 'lib/assets/img/scout.jpeg',
    isUnitCard: true,
    attackPower: 2,
    type: CardType.ability,
    description: 'A scout that gathers intelligence on enemy positions.',
  );

  static const CardData naptha = CardData(
    title: 'Naptha',
    imagePath: 'lib/assets/img/naptha.jpeg',
    isUnitCard: false,
    attackPower: 0,
    type: CardType.ability,
    description:
        'Burning hot naptha, removes a random enemy unit from the battlefield.',
  );

  static const CardData burningProjectile = CardData(
    title: 'Burning Projectile',
    imagePath: 'lib/assets/img/burning-projectiles.jpeg',
    isUnitCard: false,
    attackPower: 0,
    type: CardType.ability,
    description:
        'A burning projectile that damages the highest strength enemy unit(s), setting their attack power to 1.',
  );
}
