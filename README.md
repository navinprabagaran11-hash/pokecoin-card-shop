# PokéCoin Card Shop

A fan-made Pokémon TCG pack-opening and collecting simulator. Everything runs in the browser.

**Play:** https://navinprabagaran11-hash.github.io/pokecoin-card-shop/

- PokéCoins are fictional and have no real-money value.
- Each player gets their own trainer account, saved in their own browser. Progress is never shared between players.
- Progress saves automatically after every action and survives updates. A backup (profile, top right) is only needed to move to another device or browser.
- Open pages notice new versions and offer to update; saves are kept.

## Adventure mode

New trainers start in Adventure mode. You pick a starter (Pikachu, Charmander, Squirtle, Bulbasaur or Eevee) and walk around the town of Maplebrook.

- Walk with the arrow keys or WASD (hold Shift to run). On a phone, drag anywhere to steer, or tap a spot or a building to walk there.
- Walk into a door to go inside. Kettle Corner Cards sells packs, boxes and singles; MaxiMart sells blisters, bundles, ETBs and premium collections; the PCG Grading Lab grades and repairs; the Auction House, Battle Gym, Library, Town Hall and Market Square have the rest.
- Earn coins by delivering parcels from the Post Office, picking up litter and recycling it in the green bins, grabbing sparkles on the ground, and working jobs inside the buildings.
- Coins are harder to earn than in Classic mode: you start with 600, jobs have smaller daily limits, there is no passive income, and selling cards back costs a 30% fee.
- Maplebrook is a 96×72-tile town with four streets and two avenues, sixteen houses with addresses, a river with bridges, Riverside Park with a pond, a parking lot and a market plaza. Bean There Café and the Maplebrook Bank are new.
- Cars drive in lanes and stop at traffic lights and for pedestrians. Townspeople walk the sidewalks.
- Time of day follows your real clock: windows, street lamps and headlights light up at night. Sometimes it rains.
- Tap the minimap (or press M) to open the full town map, then tap a place to walk there.
- Each shop has a drawn interior with a shopkeeper.
- Older accounts stay in Classic mode with the old menus. To play Classic with a new account, tick "Classic mode instead" when you create it.

## Online saves (optional)

To let players log in with a name and password on any device, the game uses a free [Supabase](https://supabase.com) project. Run [`supabase-setup.sql`](supabase-setup.sql) in its SQL Editor, then put the project URL and publishable key into the build config. Passwords are stored hashed, and no email is collected.

Fan-made for fun. Not affiliated with, endorsed by, or sponsored by Nintendo, Creatures, GAME FREAK or The Pokémon Company. Card data and images come from pullrates.com; pull rates come from TCGplayer's published studies.
