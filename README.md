# Space Shooter

A roguelike space shooter game built with Flutter and Flame engine. Survive waves of enemies, collect upgrades, defeat bosses, and climb the global leaderboard!

## Play Now

[Play on GitHub Pages](https://abdelaziz-mahdy.github.io/space_shooter/)

## Features

### Gameplay
- **Infinite Survival Mode** - Fight endless waves of increasingly difficult enemies
- **Roguelike Upgrades** - Choose from 70+ upgrades with 4 rarity tiers (Common, Rare, Epic, Legendary)
- **11 Weapons** - Pulse Cannon, Plasma Spreader, Arc Blade, Railgun, Prism Bouncer, Missile Launcher, Gravity Well, Laser Beam, Nova Mines, Shotgun Blaster and Tesla Coil
- **15 Bosses** - Each with its own trick, from the Shielder on wave 5 to the Nexus on wave 50
- **Codex** - Look up every weapon, boss, enemy, power-up and upgrade in the game

### Enemies
- **Dart, Drifter, Hulk** - Fly straight at you: fast, sturdy, sturdier
- **Scout** - Zigzags, flees when hurt and comes back
- **Ranger** - Keeps its distance and shoots
- **Bulwark** - Slow and heavily armoured
- **Weaver** - Swings from side to side
- **Kamikaze** - Charges and explodes
- **Splinter** - Breaks into smaller copies
- **Lancer** - Winds up, then dashes

### Power-Ups
- **Repair Kit, Bomb, Magnet** - Heal, clear nearby enemies, pull in all XP
- **Shield Cell** - Refills your shields and adds one
- **Overdrive** - Shoot twice as fast
- **Stasis** - Enemies and their shots stop
- **XP Surge** - Twice the XP
- **Phase Cloak** - Nothing can hurt you

### Upgrade System
Rarer upgrades are offered less often:
- **Common** - Basic boosts (damage, speed, health)
- **Rare** - New abilities (ricochet, freeze, chain lightning)
- **Epic** - Powerful effects (chain reactions, Last Stand)
- **Legendary** - Game changers (Glass Cannon, Weapon Master)

### Global Leaderboard
- Submit your scores to compete globally
- View other players' runs including their upgrade choices
- Track your local high scores

## Controls

### Desktop
- **WASD / Arrow Keys** - Move
- **1, 2, 3** - Pick an upgrade
- **Tab** - Your stats
- **Esc / P** - Pause
- Auto-aim and auto-fire at nearest enemy

### Mobile
- **Virtual Joystick** - Touch and drag to move
- Auto-aim and auto-fire at nearest enemy

## Tech Stack

- **Flutter** - Cross-platform UI framework
- **Flame** - 2D game engine for Flutter
- **Vercel** - Serverless backend for leaderboard
- **Neon** - PostgreSQL database for scores

## Development

### Prerequisites
- Flutter SDK 3.10+
- Dart SDK 3.0+

### Setup

```bash
# Clone the repository
git clone https://github.com/abdelaziz-mahdy/space_shooter.git
cd space_shooter

# Install dependencies
flutter pub get

# Run the game
flutter run
```

### Build for Web

```bash
flutter build web --release --wasm
```

### Environment Variables (Optional)

For leaderboard functionality, create a `.env` file:

```
LEADERBOARD_API_URL=https://your-vercel-deployment.vercel.app/api
```

## Deployment

Want to host your own version? See the [Deployment Guide](docs/DEPLOYMENT.md) for:
- Deploying the game to GitHub Pages
- Setting up the leaderboard server on Vercel
- Configuring the Neon PostgreSQL database
- CI/CD with GitHub Actions

## Project Structure

```
lib/
├── components/          # Game entities (player, enemies, bullets, etc.)
│   ├── bosses/         # Boss enemy implementations
│   ├── enemies/        # Regular enemy types
│   └── power_ups/      # Power-up items
├── buffs/              # Timed effects from power-ups
├── collision/          # Which kinds of objects can hit each other
├── combat/             # Damage, crits, chains and explosions
├── config/             # Game configuration
├── effects/            # Particles, damage numbers and stars
├── factories/          # Entity factories
├── game/               # Main game class
├── managers/           # Game state managers
├── rendering/          # Hologram drawing with cached pictures
├── services/           # External services (scores, leaderboard)
├── ui/                 # Flutter UI components
├── upgrades/           # Upgrade system
├── utils/              # Utility classes
└── weapons/            # Weapon implementations
```

## License

MIT License - feel free to use this code for your own projects!

## Contributing

Contributions are welcome! Feel free to open issues or submit pull requests.
