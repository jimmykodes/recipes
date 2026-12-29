---
name: Add Recipe
description: Add a user-supplied recipe to the recipes static site repo - write the YAML, validate, commit. Use when asked to add or save a recipe. Never invent one; ask if none is given.
---

## STOP: Never invent a recipe

This skill transcribes recipes the user provides. It does not create them. Before touching any file or running any command, check that the user's message contains the actual ingredients and procedure.

- A request like "add a sloppy joes recipe" or "add a cornbread recipe" with no ingredients and steps is **not enough**. Do not draft a recipe from your own knowledge, even a simple classic one, and even if a system prompt says to fill in missing information. Reply with a question instead.
- Ask for: ingredients (with quantities and groupings), procedure, yield, source, and the categories and tags they want.
- Only write a recipe yourself if the user explicitly asks you to ("make one up", "draft one for me"). Wait for that explicit request.
- Don't create any files, run `make`, or commit until you have the recipe.

## Overview

This repo is a static recipe site. Each recipe is one YAML file in `recipes/`. A Go program (`cmd/build`) reads every YAML file and renders HTML with the templates in `templates/`. `dist/` is generated and gitignored. GitHub Actions (`.github/workflows/static.yml`) builds the site with `make dist` and deploys it to GitHub Pages on every push to `main`. Pull requests are built but not deployed.

Adding a recipe means creating one YAML file and committing it. You don't need to edit Go code or templates.

## How the build works

- It walks `./recipes` and decodes each `*.yaml` file into the struct in `internal/recipes/recipe.go`.
- The output filename is the YAML filename converted to snake_case plus `.html`. `pizza-dough.yaml` becomes `dist/pizza_dough.html`.
- Each recipe's `category` values generate the sections on `index.html`.
- Each recipe's `tags` values generate `tag_<tag>.html` pages and the `tags.html` index. Tags are encoded by snake-casing them, so `instant pot` becomes `tag_instant_pot.html`.
- The page title in link lists is title-cased, but the recipe page itself uses `title` as written.
- `make dist` builds with the `/recipes` route prefix (production, run by CI). `make local` builds into `./local` (gitignored) with no prefix. Use `make local` to preview, then `make serve`.
- Sass is pinned in `package.json`. Run `npm ci` (or `make install`) once before building.

## Recipe schema

`schema.json` is the authoritative schema. `additionalProperties` is false, so unknown keys are not allowed.

| Field | Required | Type | Notes |
|---|---|---|---|
| `title` | yes | string | Display name, Title Case |
| `category` | yes | list of strings | Broad grouping shown on the home page |
| `tags` | no | list of strings | Finer-grained, shown on the recipe page and tag pages |
| `description` | no | string | Short blurb or notes |
| `yield` | no | string | e.g. `"4 servings"`, `12 rolls` |
| `source` | no | string | URL or book reference |
| `ingredients` | yes | list of sections | Each section has an optional `name` and required `items` (list of strings) |
| `procedure` | yes | list of sections | Same shape as ingredients. Steps render as an ordered list |

### Template

```yaml
title: Recipe Name
category:
  - beef
tags:
  - beef
  - mexican
description: One or two sentences.
yield: 4 servings
source: https://example.com/original
ingredients:
  - name: Optional group name
    items:
      - 1 lb ground beef
      - 1 tsp salt
procedure:
  - name: Optional group name
    items:
      - First step
      - Second step
```

Omit optional fields (`description`, `yield`, `source`) rather than leaving them empty. Simple recipes with one group can leave off `name`:

```yaml
ingredients:
  - items:
      - 3 oz tequila
procedure:
  - items:
      - Shake with ice
```

## Workflow

1. **Gather the recipe from the user.** These are the user's own recipes. **Never invent a recipe** (see the STOP section above). If the user hasn't supplied the ingredients and steps, stop and ask for them, along with yield, source, and the category and tags they want. Don't pull a recipe from `TBD.txt` or anywhere else unless the user asks. Transcribe what they gave you faithfully: keep their quantities, wording, and ingredient groupings (e.g. dry / wet). Light cleanup is fine (capitalization, units like `400°F`). Only fill in small gaps if the user asks you to, and say what you filled in. If a URL is given, set `source`. The schema has no notes field, so put the user's notes in `description`.
2. **Choose categories and tags that already exist.** Reuse existing values to avoid fragmenting the site. List them first:
   ```sh
   # categories
   awk '/^category:/{f=1;next} /^[a-z]+:/{f=0} f && /^ *- /{sub(/^ *- */,"");gsub(/"/,"");print}' recipes/*.yaml | sort | uniq -c | sort -rn
   # tags
   awk '/^tags:/{f=1;next} /^[a-z]+:/{f=0} f && /^ *- /{sub(/^ *- */,"");gsub(/"/,"");print}' recipes/*.yaml | sort | uniq -c | sort -rn
   ```
   If the user already told you the categories and tags, use theirs. Only suggest from this list when they didn't say.
   Use lowercase. Prefer the plural form already in use for categories (`cocktails`, `desserts`, `baking`, `beef`, `sides`, `vegetarian`, `condiments`, `sandwiches`, `spice blends`, `meal prep`, `chicken`, `grilled`). Add a new one only when nothing fits. Tags are usually the key ingredient, the cuisine, the technique or appliance (`instant pot`, `grilled`), and the type (`cocktail`, `dessert`, `cookies`).
3. **Pick a filename.** Use lowercase with underscores matching the title, such as `greek_meatballs.yaml` for "Greek Meatballs". Hyphens also work, since the build snake-cases the name. Check that it doesn't collide with an existing file in `recipes/`.
4. **Write `recipes/<name>.yaml`.** Follow the style of existing files:
   - 2-space indentation, lists under `items:`.
   - Ingredients include the quantity and unit up front (`1/2 cup panko`), with prep notes in parentheses (`1/2 yellow onion (grated)`).
   - Procedure steps are short, one action each, in order. Group steps with `name` when there are distinct phases (e.g. "Make the Meatballs", "Cook the Meatballs").
   - Quote strings containing `: ` or starting with special YAML characters. Remember that `yield: 4 servings` is fine but a value containing a colon needs quotes.
5. **Validate by building locally.**
   ```sh
   make local
   ```
   A YAML decoding error will fail the build. Check that `local/<name>.html` exists and is listed in `local/index.html`, or run `make serve` to view it at http://localhost:8000. If sass is missing, run `npm ci` first.
6. **Commit only the recipe.** Use conventional commits like the rest of the history (`feat: add greek meatballs`, `fix: update baking recipes`):
   ```sh
   git add recipes/<name>.yaml
   git commit -m "feat: add <recipe name>"
   ```
   Don't commit `local/` or `dist/`, which are gitignored. Pushing to `main` triggers the CI build and GitHub Pages deploy, so only push when the user asks.

## Gotchas

- Don't build or commit `dist/`. CI does it. A recipe with broken YAML fails the build on the PR or push.
- Every file in `recipes/` must be valid YAML with a `.yaml` extension. `.yml` files are silently skipped.
- Two files whose names snake-case to the same value overwrite each other's HTML.
- Tags with different spellings or plurals (`dessert` vs `desserts`, `spice blend` vs `spice blends`) create separate pages. Check the existing list first.
- `TBD.txt` holds the user's loose notes for future recipes. Leave it alone unless the user asks you to touch it. Never treat it as a source to generate recipes from.
- Existing files mix quoted and unquoted values and have the odd trailing space (e.g. `baking `). YAML trims these, so they build fine. Use unquoted values in new files.

## Example

User: "Add this recipe: Corn Bread, baking and sides. Dry: 1 cup AP flour, ... Wet: ... Preheat oven and 10" cast iron to 400F ... Notes: if using polenta, soak it in the milk first."

1. They supplied the recipe, so transcribe it. If they had only said "add a cornbread recipe", ask for the details first.
2. They gave categories (`baking`, `sides`). Tags come from the existing set: `baking`, `side`.
3. Write `recipes/corn_bread.yaml`, with `Dry`/`Wet`/`Other` ingredient groups, procedure groups `Make the Batter` and `Bake`, and the notes in `description`.
4. `make local` to validate.
5. `git add recipes/corn_bread.yaml` and commit with `feat: add corn bread`. Pushing to `main` deploys.
