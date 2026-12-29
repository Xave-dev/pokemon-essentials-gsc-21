# Pokémon Essentials GSC v21.1 (unique version)

A minimal base for creating Game Boy Color-style Pokémon fangames (Generation II: Pokémon Gold, Pokémon Silver and Pokémon Crystal) with RPG Maker XP.

It is based on Pokémon Essentials v21.1, with the v21.1 Hotfixes (1.0.9) already integrated in its scripts.

## Notes

This project has been released to the public and is free to use. Its development has been permanently and irrevocably discontinued. No support will be provided, other than resolving doubts on the Makers' Nest server.

New versions won't be released, either to fix bugs or to add further content. Anyone who would like to create a version that expands or improves this project is kindly asked to contact the dev team members first.

The development team also kindly asks that this project not be published anywhere other than this repository. Anyone who would like to share it on forums or blogs is asked to contact dev team members first, and always on sites that contain no advertising and do not seek to profit from it. This project must not be used for commercial purposes.

These notes refer to this base itself, not to the fangames made with it. Non-commercial fangames created with this kit may be published freely, as long as proper credit is given.

## What is included

- Tilesets, characters, trainers and Pokémon from the Game Boy Color games. Later generations data is kept, but species after #251 (Celebi) have no graphics.
- UI: Load, pause menu, Pokédex, party, summary, Pack, Pokégear (clock, map, phone and radio), Trainer Card, save, options, PC, Pokémon storage, item storage and battle screens.
- One battle animation for the physical moves and another for the special and status moves of each type, recreated from Pokémon Crystal. Which one each type uses is set in `TYPE_ANIMATIONS`, in `011_Battle/004_Scene/004_Scene_PlayAnimations.rb`. A move can be given its own animation with the animation editor.
- Everything else (mini-games, Battle Frontier, Move Reminder, Mystery Gift, Purify Chamber...) shows the message "This UI/feature is not available.". See `016_UI/022_UI_NotAvailable.rb`.

## Credits
- **Pokémon Essentials GSC dev team**: Xaveriux, taynathon, Caruban, with the indispensable help of InTheLight, Neoxaivus and Rique.
- **Pokémon Essentials**: Maruno and all of its contributors - https://github.com/Maruno17/pokemon-essentials
- **mkxp-z**: Roza, based on Ancurio et al. 
- **pret/pokecrystal**: an indispensable source for original resources (graphics, layouts, data...) https://github.com/pret/pokecrystal
- **Music and sound effects**: from Pokémon Crystal, by Junichi Masuda, Go Ichinose and Morikazu Aoki (GAME FREAK)
- Pokémon, its original graphics and its music are property of Nintendo, Creatures Inc. and GAME FREAK inc. This is a non-profit project and is not affiliated with them.
