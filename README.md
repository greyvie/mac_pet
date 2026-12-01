# Mac Pet

A little round pink pixel puffball with a leaf sprout that naps at the bottom of your screen when your list is clear, and walks around while you have unfinished to-dos. Click it to open a to-do list that's saved between launches.

![Tree stages](preview.png)

## Build & run

```sh
./build.sh
./MacPet &
```

- **Click** the pet: open/close the to-do list
- **Right-click** the pet: quit

The longer your oldest unfinished task sits there, the bigger the tree on its head gets. It grows one stage every hour, up to a blossoming tree after 6 hours. Clear your list and it resets to a sprout.

To-dos are stored in `~/Library/Application Support/MacPet/todos.json`.

## Start at login

```sh
./install-login.sh
```

To undo: `launchctl unload ~/Library/LaunchAgents/com.greyvie.macpet.plist && rm ~/Library/LaunchAgents/com.greyvie.macpet.plist`

Render the sample image of every tree stage: `./MacPet --preview preview.png`
