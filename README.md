# Pokémon Essentials GBC

A minimal base for creating Pokémon fangames in the style of the Game Boy Color games (Generation II) with RPG Maker XP.

It is based on Pokémon Essentials v21.1, with the v21.1 Hotfixes (1.0.9) already integrated in its scripts.

## What is included

- Tilesets, characters, trainers and Pokémon from the Game Boy Color games. The data of later generations is kept, but species after #251 have no graphics.
- Load, pause menu, Pokédex, party, summary, Pack, Pokégear (clock, map, phone and radio), Trainer Card, save, options, PC, Pokémon storage, item storage and battle screens.
- One battle animation for the physical moves and another for the special and status moves of each type, recreated from Pokémon Crystal. Which one each type uses is set in `TYPE_ANIMATIONS`, in `011_Battle/004_Scene/004_Scene_PlayAnimations.rb`. A move can be given its own animation with the animation editor.
- Everything else (mini-games, Battle Frontier, Move Reminder, Mystery Gift, Purify Chamber...) shows the message "This UI/feature is not available.". See `016_UI/022_UI_NotAvailable.rb`.

## Testing and releasing

- Debug Mode is on while `Game.rxproj` is in the game's folder, even when opening `Game.exe` directly. The splash screens and the title screen are only skipped when playtesting from RPG Maker XP. Delete that file (and the `PBS` folder) from the version of a game that is released to players.
- All the outdoor maps are connected. Johto and Kanto are linked by the Magnet Train (Goldenrod City - Saffron City) and by surfing east from New Bark Town.

## Credits

- **Pokémon Essentials**: Maruno and all of its contributors - https://github.com/Maruno17/pokemon-essentials
- **pret/pokecrystal**: reference for the original graphics, layouts and encounter data - https://github.com/pret/pokecrystal
- **Music and sound effects**: from Pokémon Crystal, by Junichi Masuda, Go Ichinose and Morikazu Aoki (GAME FREAK)
- Pokémon, its original graphics and its music are property of Nintendo, Creatures Inc. and GAME FREAK inc. This is a non-profit project and is not affiliated with them.
