# Rough screen flow

Type: prototype
Status: resolved
Blocked by:

## Question

What screens does v0 have and how does the user move between them?

## Answer

Two screens plus a mini player bar. Tapping an episode starts it in place; there is no separate full player screen in v0.

- Home: feed address field, Add button, and the saved feeds list below.
- Episodes: show title, list of episodes, and a mini player bar pinned at the bottom with the episode title and play/pause.

## Sketch

Screen 1: Home                Screen 2: Episodes
+-------------------+         +-------------------+
| [feed address___] |         | < Show title      |
| [Add]             |         | Episode 3   >     |
| Saved feeds:      |  tap    | Episode 2   >     |
|  Show A           | ------> | Episode 1   >     |
|  Show B           |         +-------------------+
+-------------------+         | Now playing: Ep 2 |
                              | [ pause ]         |
                              +-------------------+
