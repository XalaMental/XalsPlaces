# Xal's Places

A WoW: Forever addon: a tavern sign that opens into small piles of cards for the places you need, each showing how far the nearest one is, and a compass that leads you there.

[Discord](https://discord.gg/9SwrQDJeCe)

## Features

| Card | Finds |
|---|---|
| Forge, Anvil, Fire, Mailbox | World objects |
| Inn, Flight, Stable, Bank, Auction, Repair | Town services |
| Vendors | The nearest vendor of any kind, or general goods, food and drink, reagents, ammo |
| Pets | Pet trainer (hunters) |
| Class | Your class trainer |
| Weapons | A weapon master for the skill you pick, limited to your class |
| Profession | A trainer for your rank, or the next one once you have the points for it |

* **Cards:** click the tavern sign and four piles open beside it (Town, Shops, Training, Workshop). Point at a pile and its cards fan out with the distance to the nearest one. Vendors, Weapons and Profession open a second row.
* **Places compass:** three arrows to choose from (open arc, needle, ring), the distance and destination, and a crimson trail on the world map and minimap as a line or dots. Drag to move; right-click to clear the compass, the map pin and TomTom's arrow.
* **Keys:** under Options > Key Bindings > AddOns > Xal's Places, set one key for the next nearest one and one to open or close the tavern sign.
* **Next and find:** a Next button beside the compass leads you to the next nearest one of the same kind. A find box above the cards takes a place you type, like `mailbox`, `forge` or `mining`.
* **Menu:** switch places on or off from the four cards on the Home page, or search for a setting. A minimap button opens it.
* **Shortest Path Forever** (optional) supplies walking paths. **TomTom** (optional) can point to the same spot.
* With [Xal's Xpedited Routes](https://www.curseforge.com/wow/addons/xals-xpedited-routes) installed, Routes runs Places and this addon steps aside, but its minimap button stays as the way into just the Places settings. Newer locations are used either way (Routes 3.3.0 and later).

## Screenshots

![The menu](https://raw.githubusercontent.com/XalaMental/XalsPlaces/main/images/places-menu.png)
![The three arrows](https://raw.githubusercontent.com/XalaMental/XalsPlaces/main/images/places-arrows.png)
![The Compass page](https://raw.githubusercontent.com/XalaMental/XalsPlaces/main/images/places-compass.png)
![The four piles](https://raw.githubusercontent.com/XalaMental/XalsPlaces/main/images/places-piles.png)
![Town](https://raw.githubusercontent.com/XalaMental/XalsPlaces/main/images/places-town.png)
![Shops](https://raw.githubusercontent.com/XalaMental/XalsPlaces/main/images/places-shops.png)
![Training](https://raw.githubusercontent.com/XalaMental/XalsPlaces/main/images/places-training.png)
![Workshop](https://raw.githubusercontent.com/XalaMental/XalsPlaces/main/images/places-workshop.png)

## Commands

| Command | Action |
|---|---|
| `/xplaces` | Settings |
| `/xplaces go <place>` | Nearest place, for example `mailbox`, `ammo`, `daggers` or `mining` |
| `/xplaces next` | The next nearest one of the same kind |
| `/xplaces stop` | Put the compass away |
| `/xplaces button`, `button reset` | Show, hide or reset the tavern sign |
| `/xplaces help` | List the commands |

## Installing from source

Put the folder, named `XalsPlaces`, in `_forever_\Interface\AddOns` and restart the game.

## Credits and license

By **XalaMental**. Some of the artwork in this addon was made with the help of AI tools.

All Rights Reserved. See [LICENSE.md](LICENSE.md), including the parts under their own terms.
