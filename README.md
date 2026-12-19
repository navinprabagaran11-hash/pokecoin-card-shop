# PokéCoin Card Shop

A fan-made Pokémon TCG pack-opening and collecting simulator. Everything runs in the browser.

**Play:** https://navinprabagaran11-hash.github.io/pokecoin-card-shop/

- PokéCoins are fictional and have no real-money value.
- Each player gets their own trainer account, saved in their own browser. Progress is never shared between players.
- Back up your save from your profile (tap your name, top right) to move it to another device.
- Open pages notice new versions and offer to update; saves are kept.

## Online features (optional)

Online accounts (log in on any device), leaderboards, the pull feed and trading between players use a free [Supabase](https://supabase.com) project:

1. Create a project at supabase.com.
2. Open **SQL Editor → New query**, paste all of [`supabase-setup.sql`](supabase-setup.sql), and press **Run**.
3. Copy the **Project URL** and the **publishable (anon) key** from **Project Settings → API Keys** into the game's build config.

Accounts are a trainer name and password (stored hashed). No email is collected. The tables can only be reached through the functions in the setup script.

Fan-made for fun. Not affiliated with, endorsed by, or sponsored by Nintendo, Creatures, GAME FREAK or The Pokémon Company. Card data and images come from pullrates.com; pull rates come from TCGplayer's published studies.
