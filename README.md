# Mac Pet (bunny edition)

This branch swaps the critter for a little bunny with a carrot that grows with every unfinished task. With a light carrot (0-2 tasks) it holds it in its paw and hops around happily. At 3-4 it has to sling it over its shoulder and wobbles and sweats under the weight. At 5+ the carrot is huge and the bunny hunches forward dragging it along the ground, kicking up dust, until at 6 it starts to cry.

A little pink pixel critter with a leafy cap on its back that naps at the bottom of your screen when your list is clear, and walks around while you have unfinished to-dos. Click it to open a to-do list that's saved between launches.

![Tree stages](preview.png)

## Build & run

```sh
./build.sh
./MacPet &
```

- **Click** the pet: open/close the to-do list
- **Right-click** the pet: quit

The bonsai on its head grows one stage for every unfinished task, up to a blossoming tree at 6 or more. Finish tasks and it shrinks back down. The more the tree grows, the sadder the pet gets, from happy hops to worried brows to tears. Ticking a task off gets you a hop and a heart.

To-dos are stored in `~/Library/Application Support/MacPet/todos.json`.

## Start at login

```sh
./install-login.sh
```

To undo: `launchctl unload ~/Library/LaunchAgents/com.greyvie.macpet.plist && rm ~/Library/LaunchAgents/com.greyvie.macpet.plist`

Render the sample image of every tree stage: `./MacPet --preview preview.png`
