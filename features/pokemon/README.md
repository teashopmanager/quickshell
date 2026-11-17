# features/pokemon/

Who's That Pokémon: guess the Pokémon from its silhouette.

| File | What it does |
|---|---|
| `PokemonPopup.qml` | The window and IPC `pokemon` (toggle, open, close) |
| `Pokemon.qml` | The game layout |
| `PokemonService.qml` | Fetches a random Pokémon from pokeapi.co, checks answers, keeps score |
| `components/` | `PokemonImage` (silhouette and reveal), `PokemonAnswer`, `PokemonScore` |

```sh
qs ipc call pokemon toggle
```

- Needs internet.
- Size: `popupWidth` and `popupHeight` in `PokemonPopup.qml`.
- Number of guesses: `maxAttempts` in `PokemonService.qml`.
