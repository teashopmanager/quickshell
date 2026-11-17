/**
 * PokemonService.qml
 * ------------------------------------------------------------
 * The state of the "Who's that Pokémon?" game: picks a random Pokémon,
 * fetches its name and image from PokéAPI, checks guesses and keeps score.
 *
 * HOW TO MODIFY:
 * - Change how many guesses a round allows with maxAttempts.
 * - Change which Pokémon can come up with maxPokemonId (1025 = every one).
 *
 * NOTE:
 * - Needs internet (apiUrl, pokeapi.co).
 * - Guesses ignore case and a "-male" / "-female" ending (normalizeName()).
 */

import QtQuick
import Quickshell
pragma Singleton

Singleton {
    id: root

    readonly property int maxPokemonId: 1025
    readonly property int maxAttempts: 3
    readonly property string apiUrl: "https://pokeapi.co/api/v2/pokemon/"
    property int pokemonId: 0
    property string pokemonName: ""
    property string pokemonImage: ""
    property int score: 0
    property int rounds: 0
    property int attempts: 0
    property bool loading: false
    property bool revealed: false
    property bool correct: false
    property string errorMessage: ""

    // Normalize Pokémon names for answer comparison.
    function normalizeName(name) {
        return name.trim().toLowerCase().replace(/-(male|female)$/i, "");
    }

    // Select a new random Pokémon.
    function nextPokemon() {
        let nextId;
        do {
            nextId = Math.floor(Math.random() * maxPokemonId) + 1;
        } while (nextId === pokemonId)
        pokemonId = nextId;
        pokemonName = "";
        pokemonImage = "";
        attempts = 0;
        loading = true;
        revealed = false;
        correct = false;
        errorMessage = "";
        fetchPokemon(nextId);
    }

    // Fetch Pokémon information from PokéAPI.
    function fetchPokemon(id) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return ;

            if (id !== root.pokemonId)
                return ;

            if (xhr.status !== 200) {
                root.errorMessage = "Failed to load Pokémon.";
                root.loading = false;
                return ;
            }
            try {
                const data = JSON.parse(xhr.responseText);
                const artwork = data.sprites.other["official-artwork"];
                root.pokemonName = root.normalizeName(data.name);
                root.pokemonImage = artwork.front_default || "";
                if (root.pokemonImage === "")
                    root.errorMessage = "Pokémon artwork unavailable.";

            } catch (error) {
                root.errorMessage = "Failed to parse Pokémon data.";
            }
            root.loading = false;
        };
        xhr.open("GET", apiUrl + id);
        xhr.send();
    }

    // Check an answer and count incorrect attempts.
    function checkAnswer(answer) {
        if (loading || revealed || pokemonName === "" || errorMessage !== "")
            return false;

        const normalizedAnswer = normalizeName(answer);
        if (normalizedAnswer === pokemonName) {
            correct = true;
            revealed = true;
            score++;
            rounds++;
            return true;
        }
        attempts++;
        if (attempts >= maxAttempts)
            revealPokemon();

        return false;
    }

    // Reveal the Pokémon without awarding points.
    function revealPokemon() {
        if (loading || revealed || pokemonName === "" || errorMessage !== "")
            return ;

        correct = false;
        revealed = true;
        rounds++;
    }

    // Reset the game statistics.
    function resetGame() {
        score = 0;
        rounds = 0;
        attempts = 0;
        nextPokemon();
    }

}
