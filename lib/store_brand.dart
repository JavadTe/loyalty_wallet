class StoreBrand {
  final String name;
  final String domain;
  final int color;
  final List<String> aliases;

  const StoreBrand({
    required this.name,
    required this.domain,
    required this.color,
    this.aliases = const [],
  });
}

const List<StoreBrand> availableStores = [
  StoreBrand(
    name: 'Flybuys',
    domain: 'flybuys.com.au',
    color: 0xFF0055A6,
    aliases: ['fly buys', 'flybuy', 'flybuys rewards', 'coles flybuys'],
  ),
  StoreBrand(
    name: 'Everyday Rewards',
    domain: 'everydayrewards.com.au',
    color: 0xFFFF6600,
    aliases: [
      'everyday',
      'every day',
      'every day rewards',
      'woolworths rewards',
      'ww rewards',
      'woolies rewards',
    ],
  ),
  StoreBrand(
    name: 'IKEA',
    domain: 'ikea.com',
    color: 0xFF0058A3,
    aliases: ['ikea family', 'ikea rewards'],
  ),
  StoreBrand(
    name: 'Myer',
    domain: 'myer.com.au',
    color: 0xFF111111,
    aliases: ['myer one', 'myerone', 'myers'],
  ),
  StoreBrand(
    name: 'Kmart',
    domain: 'kmart.com.au',
    color: 0xFF222222,
    aliases: ['k mart', 'k-mart', 'kamart', 'kmard', 'kmat', 'kemart'],
  ),
  StoreBrand(
    name: 'Target',
    domain: 'target.com.au',
    color: 0xFFE31837,
    aliases: ['traget', 'traged', 'taget', 'targt', 'tarjet', 'targer'],
  ),
  StoreBrand(
    name: 'Big W',
    domain: 'bigw.com.au',
    color: 0xFF005EB8,
    aliases: ['bigw', 'big w rewards', 'bigw rewards', 'big double u'],
  ),
  StoreBrand(
    name: 'Bunnings',
    domain: 'bunnings.com.au',
    color: 0xFF0B7A3B,
    aliases: ['bunnings warehouse', 'bunning', 'bunnings rewards'],
  ),
  StoreBrand(
    name: 'Coles',
    domain: 'coles.com.au',
    color: 0xFFE2231A,
    aliases: ['coles flybuys', 'coles rewards', 'cole'],
  ),
  StoreBrand(
    name: 'Woolworths',
    domain: 'woolworths.com.au',
    color: 0xFF178841,
    aliases: [
      'woolies',
      'woolworth',
      'woolworths rewards',
      'woolsworth',
      'woolies rewards',
    ],
  ),
  StoreBrand(
    name: 'JB Hi-Fi',
    domain: 'jbhifi.com.au',
    color: 0xFFFFE600,
    aliases: ['jb', 'jb hifi', 'jb hi fi', 'jbhifi', 'jb hi-fi rewards'],
  ),
  StoreBrand(
    name: 'Chemist Warehouse',
    domain: 'chemistwarehouse.com.au',
    color: 0xFFFFCC00,
    aliases: [
      'chemist',
      'chemist warehouse rewards',
      'chem warehouse',
      'chemistwearhouse',
    ],
  ),
  StoreBrand(
    name: 'Priceline',
    domain: 'priceline.com.au',
    color: 0xFFE6007E,
    aliases: ['priceline pharmacy', 'price line', 'pricline'],
  ),
  StoreBrand(
    name: 'Qantas Frequent Flyer',
    domain: 'qantas.com',
    color: 0xFFE0001B,
    aliases: ['qantas', 'frequent flyer', 'qantas points', 'qantas rewards'],
  ),
  StoreBrand(
    name: 'Velocity Frequent Flyer',
    domain: 'velocityfrequentflyer.com',
    color: 0xFF7A003C,
    aliases: [
      'velocity',
      'virgin velocity',
      'velocity rewards',
      'virgin frequent flyer',
    ],
  ),
];
