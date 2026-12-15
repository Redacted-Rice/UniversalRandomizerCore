# Universal Randomizer

Lua based randomization functions to support randomizing arbitrary lists of objects and their parameters

## Features

- Chainable API: Fluent interface for composing operations
- List/Group Management: Filter, sort, shuffle, remove duplicates, and select on Lists; Groups use `applyToEachList` / `prune` for per-key List ops
- Change Detection: Snapshot object fields and report what changed after randomization
- Pools and Grouped Pools: Lists and Groups for batch `useToRandomize`, plus stateful `Pool` / `KeyedPools` for one draw at a time
- Hybrid API: Works with both wrapper objects and plain tables
- Type-Safe: Built-in validation and helpful error messages
- Reproducible: `randomizer.setSeed` drives a portable MSVC style LCG as Lua 5.2's rand is not platform agnostic

Note: Performances, both speed and for large data sets, was not considered

## Requirements

**Lua 5.2** for native development and testing. This matches **Luaj 3.0.x** (`org.luaj:luaj-jse:3.0.1`), which implements the Lua **5.2.x** language; there is no Luaj release for Lua 5.3 or 5.4. Lua modules in this repo must stay compatible with what Luaj runs in UniversalRandomizerJava.

## License

MIT - Feel free to use in your projects!

## Version

0.9.0

## Design Philosophy

- Flexibility: Works with both objects and plain tables
- Composability: Chain operations for complex transformations
- Clarity: Clear error messages and type validation
- Non-performant: Did not worry about performance on large data sets

## Use Cases

### Game Modding
- Randomize weapon/item drops based on enemy types
- Shuffle level layouts or enemy spawns
- Create procedural loot tables with rarity tiers

### Procedural Generation
- Generate varied content from predefined pools
- Create rule-based randomization systems
- Build weighted random selection systems

### Data Shuffling
- Randomize test data while maintaining relationships
- Create reproducible random datasets
- Transform lists with complex rules

## Installation

Simply copy the `randomizer/` directory to your project and require it:

```lua
local randomizer = require("randomizer")
```

## Quick Start

### Simple List Randomization without In-Place Field Updates

```lua
local randomizer = require("randomizer")

-- Create a pool of replacement values
local pool = randomizer.list({"Apple", "Banana", "Cherry"})

-- Randomize a target list
local items = {"Item1", "Item2", "Item3"}
pool:randomize(items)

print(table.concat(items, ", "))  -- e.g., "Banana, Apple, Cherry"
```

### Grouped Randomization with In-Place Field Updates

```lua
-- Define weapons with types
local weapons = {
    {name = "sword_001", type = "melee", damage = 10},
    {name = "bow_001", type = "ranged", damage = 8},
    {name = "axe_001", type = "melee", damage = 12}
}

-- Create separate pools for each weapon type
local weaponPools = randomizer.group({
    melee = {"Sword", "Axe", "Mace", "Spear"},
    ranged = {"Bow", "Crossbow", "Rifle", "Pistol"}
})

-- Randomize the 'name' field directly on weapon objects
weaponPools:randomize(weapons, function(weapon)
    return weapon.type
end, "name")  -- "name" is the field to update

-- Each weapon.name is now updated in place based on weapon.type
-- Other fields (damage, type) remain unchanged

-- Or use a custom setter function for complex updates:
weaponPools:randomize(weapons, function(weapon)
    return weapon.type
end, function(weapon, newName, index)
    weapon.name = newName
    weapon.renamed = true
end)
```

### Chainable Operations

```lua
local numbers = randomizer.list({5, 2, 8, 2, 1, 9, 5, 3})

local result = numbers
    :removeDuplicates()  -- {5, 2, 8, 1, 9, 3}
    :sort()              -- {1, 2, 3, 5, 8, 9}
    :filter(function(x) return x > 3 end)  -- {5, 8, 9}

print(table.concat(result:toTable(), ", "))  -- "5, 8, 9"
```

## More Examples

See `example.lua` for examples showing many features and typical use cases for how this library is expected to be used

Run the examples:

```bash
lua example.lua
```

## Core Concepts

This is a high level explanation of the main ideas in this library. For full API details, check out the comments in the code.

### Lists

A **List** is a wrapper around array-like Lua tables. They are primarily used to allow further refinement or downselecting of the list and are used to hold the items being randomized as well as basic pools to select values from for randomization.

**Key behaviors:**
- Lists are read-only - operations like `filter()`, `shuffle()`, `removeAllMatches()`, and similar helpers return new Lists without changing the original
- You can chain operations together (e.g., `list:filter(...):sort(...):shuffle(...)`)
- Lists can be used as **pools** for randomization - when you randomize items, values are picked from the pool
- Prefer `toTable()` when you need a plain array for item level edits (consume, insert, index). Use `List.backedBy(array)` when you want a List view over an existing array without copying

Example: If you have a List of weapon names `{"Sword", "Axe", "Bow"}`, you can use it to randomly assign weapons to characters in your game.

### Groups

A **Group** is a collection of multiple Lists, each associated with a specific key. THis is primarily meant to provide bulk, subset randomization of lists. For example if you want to randomizing something by type, you could loop through each type and downselect a List or instead you can use a group with type as the key to randomize in bult

**When to use Groups:**
- You need different pools based on some condition (e.g., different weapon pools for melee vs ranged)
- You want to randomize items differently depending on their properties
- You have categorized data that should stay separate

Example: a Group might have `melee = {"Sword", "Axe"}` and `ranged = {"Bow", "Crossbow"}`. When randomizing, you pick which pool to use based on the weapon's type.

### Pool

A **Pool** holds choices you draw from one at a time. Use it when batch `useToRandomize` is not enough, for example trial and error (draw, check a rule, reject and remove bad picks) or any loop where the pool changes between draws.

**When to use a Pool instead of a List pool:**
- You need **`draw()`** in a loop rather than assigning every target in one call
- You want to **`removeFromPool`** after a failed attempt
- You care about **consumesSelected** state split between the working pile (`pool`) and drawn pile (`used`)

Example: draw random shapes until one passes a filter, and drop rejected shapes from the pool so they are not picked again.

### Keyed Pools

A **KeyedPools** is a map of **Pool** instances under keys. Build one from a plain table of arrays, or from a **Group** (each keyed list becomes its own Pool).

**When to use KeyedPools:**
- Several keyed pools with `consumesSelected` keyed by category (type, stage, rarity bucket, etc.)
- Priority-ordered fallback: try pool `b`, then `a`, with **`drawFirstAvailable({ "b", "a" })`**
- Planning how many names are left before committing: **`remainingForKeys`**, **`firstKeyWithCapacity`**, **`tryReserveKey`** (soft reservations, no state change on the pools)

### Common List Operations

**`select`** - Extract specific values from items. If you have a list of items with a `name` field, `select("name")` gives you a list of just the names. Use `list(items):select("field")` to build a pool from a plain table. Field and method getters also accept colon-separated paths such as `"getHost:type"`.

**`filter`** - Keep only items that match a condition. For example, `filter(function(x) return x.health > 5 end)` keeps only items with health greater than 5.

**`findFirst`** - Return the first item that matches a condition (function or field/method path), or `nil` if none match. For example, `findFirst(function(x) return x.health > 5 end)` or `findFirst("isAttack")`.

**`flatMap`** / **`flatten`** - Map items to nested lists/arrays then flatten one level, or flatten nested lists already in the List.

**`removeFirstMatch`** / **`removeAllMatches`** - Return a new List with the matching item(s) removed. `removeFirstMatch` also returns the removed item as a second value. Default matching uses `==` for scalars and `deepEqual` for tables.

**`toTable`** - Deep copy the List contents into a plain array table for item level manipulation outside the List API.

**`removeDuplicates`** - Drop duplicate values while keeping the first occurrence. Primitives compare directly. Tables compare by content, not reference.

**`shuffle`** - randomly reorder the items in the list. Like shuffling a deck of cards.

### Group Helpers

Groups do not re-expose List stream methods. Apply List ops per keyed list with **`applyToEachList`**:

```lua
local filtered = itemPools
    :applyToEachList("filter", function(item) return #item > 5 end)
    :prune()  -- drop keys whose lists became empty
```

**`removeAllValueMatches`** / **`removeAllKeyMatches`** - Return a new Group with matching values or keys removed. Same default matcher rules as List remove helpers.

**`prune`** - remove keys that currently have empty lists.

**`groupCount`** / **`itemCount`** - number of keyed lists, and total items across all lists.

**`mapToList`** - map each key/list pair to a value and collect the results into a List (skips nil).

**`mapToTable`** - map each key/list pair to a plain table entry (`newKey [, newValue]`). Nil keys drop the entry.

**`remap`** - remap keys into a new Group. Returning a List as `newValue` nests that List as one item under the new key (useful for regrouping whole lists).

**`toList`** - concatenate every keyed list into one List.

### Change Detection

`randomizer.changedetector` tracks field values on objects you register. Call `takeSnapshots()` before randomizing and `detectChanges()` after to see what changed. Table fields are snapshotted as copies so in-place edits still show up.

### Seeds and reproducibility

Call `randomizer.setSeed(number)` before randomized operations. The library uses a portable MSVC style linear congruential generator (LCG), not built in Lua Random as that is not consistent across platforms.

### How Randomization Works

The library can randomize items in two ways:

- In-place modification - The expected typical pattern. You pass a list of objects, and the library directly modifies their fields (like `weapon.name` or `character.weapon`). YOur original objects get updated.

- Creating new lists - operations like `shuffle()`, `filter()`, and `sort()` return new Lists without modifying the original. This lets you safely chain operations together.

**Understanding Randomization Arguments**

**`toRandomize`** - the list of items that are going to be modified in place with the new values

**`pool`** - the list or group of values that can be selected from when randomizing

String getters and setters passed to `select`, `groupBy`, `useToRandomize`, and related APIs support the same colon-separated paths as `utils.getValue` / `utils.setValue` (for example `"host:type"` or `"getHost:setValue"`).

`utils.getValue` returns the raw extracted value, including Java enum userdata. Grouping and grouped `useToRandomize` selectors pass those values through `utils.asTableKey` so userdata enums become stable string keys. Use `select` when you want the real enum value for assignment. After `groupBy` on an enum field, look up groups with the stringified enum name (for example `group:get("FIRE")`), not the enum userdata value.

**`poolOptions`** - defines how the pool behaves. All options default to false/nil unless otherwise specified

- **`consumesSelected`** - when true, each selected item is removed from the working pool and appended to `used`. When false, items stay in the working pool for every draw (sampling with replacement). Note: The `used` pile can also hold values removed by `constraintRemovesFailures` even when `consumesSelected` is false whgch can then be restored by `regenerate()`/`autoRegenerates`.

- **`autoRegenerates`** - when `consumesSelected` is true, refills the working pool from `used` when it is empty so drawing can continue. If false, an exhausted pool errors or returns nil depending on `errorOnExhausted`.

- **`errorOnExhausted`** - on Pool `draw`, when the pool cannot draw and this is false, returns nil. When true, raises an error instead. Can be useful for retry vs abort behavior.

- **`constraintFn`** - optional `function(target, candidate)` for `drawWithConstraint` / `useToRandomize`. If the function returns falsey, the candidate is not accepted. Only truthy returns are chosen and if there are none, it will return nil/error. Rejected candidates stay in the working pool unless `constraintRemovesFailures` is set.

- **`constraintRemovesFailures`** - when false, rejected candidates stay in the working pool (order preserved). When true, rejected candidates are removed from the working pool and appended to `used` so they are not tried again until the pool regenerates. The winning candidate stays in the working pool when `consumesSelected` is false (sampling with replacement). Only failed values are moved to `used` in that case.

## LDoc Generated Docs

Uses LDoc to generate documentation from the code

Install LDoc:

```bash
luarocks install ldoc
```
Note: On windows the bat creation doesn't seem to work correctly and needs to be manually created

Generate all lua docs:

```bash
ldoc .
```

The files will be generated in the `docs` folder.

## Testing, Coverage, Static Analysis, and Formatting

Requires **Lua 5.2** (same language level as embedded Luaj) and LuaRocks packages for that version (see below). `.busted` uses `lua5.2` on Unix and `lua52` on Windows.

### Setup

Install Lua **5.2**, LuaRocks, then dev tools:

```bash
./install-dev.sh --with-system-deps   # Linux / WSL / CI (apt + luarocks rocks + StyLua)
./install-dev.sh                      # if lua5.2 and luarocks are already on PATH
```

On windows you must install Lua 5.2 and LuaRocks manually. Then run the install dev bat to setup and install the rest
```bat
install-dev.bat
```

`-f` / `-F` use `build/stylua/`, or `stylua` on `PATH`, or `STYLUA`.

### Running Tests, Coverage, and Static Analysis

From this directory, use the helper script (configures LuaRocks paths for Lua 5.2):

```bash
chmod +x run.sh   # once
./run.sh          # same as ./run.sh -t
```

On Windows, `run.bat` mirrors `run.sh`:

```bat
run.bat           REM same as run.bat -t
```

Modes (`run.sh` flags - anything else is passed through to **busted** or **luacheck**):

| Flag | Action |
|------|--------|
| `-t` | Run tests with **busted** (default when no mode flag is given) |
| `-c` | Run tests with **busted** and coverage (`luacov`) |
| `-s` | Run **luacheck** on `randomizer`, `spec`, `example.lua` (fails on warnings or errors) |
| `-f` | Apply **StyLua** formatting (`randomizer/`, `spec/`, `example.lua`) |
| `-F` | Verify **StyLua** formatting (CI `formatCheck`) |

Run just functional or just unit tests:

```bash
./run.sh -t -r unit
./run.sh -t -r functional
./run.sh -r unit          # -t is optional
```

On Windows:

```bat
run.bat -t -r unit
run.bat -r functional
```

Run specific test files:

```bash
./run.sh spec/unit/list_spec.lua
./run.sh spec/unit/group_spec.lua
```

On Windows:

```bat
run.bat spec\unit\list_spec.lua
run.bat spec\unit\group_spec.lua
```

### Test Explanations

**Unit Tests**:
`spec/unit/` directory
All unit tests can be run with the following command

```bash
./run.sh -r unit
```

Current unit tests
- `spec/unit/list_spec.lua` - List class tests
- `spec/unit/group_spec.lua` - Group class tests
- `spec/unit/pool_spec.lua` - Pool class tests
- `spec/unit/keyedpools_spec.lua` - KeyedPools class tests
- `spec/unit/utils_spec.lua` - Utility functions tests
- `spec/unit/changedetector_spec.lua` - Change detector tests
- `spec/unit/init_spec.lua` - Standalone functions tests

These unit tests cover:
- Individual method testing
- Edge cases and error handling
- API correctness verification

**Functional Tests**:
`spec/functional_spec.lua` spec file
All functional tests can be run with the following command

```bash
./run.sh -r functional
```

These functional tests cover:
- real-world use case scenarios
- game modding (weapon randomization, enemy loot)
- procedural generation (dungeon rooms)
- complex multi-stage processing
- integration testing

**Coverage Helper Tests**:
`spec/clear_coverage.lua` is not a test but a helper to automatically clear code coverage
statistics when you run to check coverage

### Code Coverage

Run tests and generate a coverage report:

```bash
./run.sh -c
./run.sh -c -r unit
```

On Windows:

```bat
run.bat -c
run.bat -c -r unit
```

You shouldn't need to run `luacov` manually to generate the coverage report - this should be done automatically as part of running busted with coverage. This also uses the
`spec/clear_coverage.lua` script to clear the coverage data from previous runs each time
it is run.

Report is generated in `luacov.report.out`. The library currently has > 99% coverage

### Static Analysis

Run static checks on all files:

```bash
./run.sh -s
```

On Windows:

```bat
run.bat -s
```

### Formatting (StyLua)

`.stylua.toml` matches UniversalRandomizerJava. After **Setup**, `run.sh -f` / `run.bat -f` format `randomizer`, `spec`, and `example.lua`. `-F` is format check used by CI

### CI

CI runs the following:

`.github/workflows/ci.yml`: `./install-dev.sh --with-system-deps`, then `./run.sh -F`, `./run.sh -s`, and `./run.sh -t`. Luacheck exits with code 1 when there are warnings, so CI treats warnings as failures until relaxed via config or workflow.
