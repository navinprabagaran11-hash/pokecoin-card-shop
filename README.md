# PokéCoin Card Shop

A fan-made Pokémon TCG pack-opening and collecting simulator. Everything runs in the browser.

**Play:** https://navinprabagaran11-hash.github.io/pokecoin-card-shop/

- PokéCoins are fictional and have no real-money value.
- Each player gets their own trainer account, saved in their own browser. Progress is never shared between players.
- Progress saves automatically after every action and survives updates. A backup (profile, top right) is only needed to move to another device or browser.
- Open pages notice new versions and offer to update; saves are kept.

## Online saves (optional)

To let players log in with a name and password on any device, the game uses a free [Supabase](https://supabase.com) project. Run [`supabase-setup.sql`](supabase-setup.sql) in its SQL Editor, then put the project URL and publishable key into the build config. Passwords are stored hashed, and no email is collected.

Fan-made for fun. Not affiliated with, endorsed by, or sponsored by Nintendo, Creatures, GAME FREAK or The Pokémon Company. Card data and images come from pullrates.com; pull rates come from TCGplayer's published studies.
