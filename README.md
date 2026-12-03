# Recipe Profit

Adds a **Crafted Profit:** row to learnable crafting recipe tooltips in WoW Forever, including recipes you hover over while browsing the Auction House. Requires Auctionator for Forever.

## Install

1. Extract the ZIP into `World of Warcraft\_forever_\Interface\AddOns\`. The resulting path should be `AddOns\ForeverRecipeProfit\RecipeProfit.toc`.
2. Restart WoW Forever and enable **Recipe Profit** and **Auctionator** in the character select AddOns list.
3. Run an Auctionator scan to populate its prices, then hover over a recipe, plan, pattern, or schematic. The profit row appears under Reagents when that section can be identified, and at the end of the item's tooltip otherwise.

## How the estimate works

**Profit per craft = (output price × minimum batch size) − sum of (reagent price × required quantity).**

The estimate uses Auctionator's cached per-unit prices for the current auction house. It covers one craft before auction fees, deposits, and the cost of acquiring the recipe. Optional reagents are excluded. If any needed price is missing, the row reads **Missing Auctionator prices**. A required choice between reagents or a recipe without an auctionable output also gets a status in place of a number.

## Source layout

- `Recipes.lua` resolves the item to a crafting spell and reads Blizzard's current recipe schematic.
- `RecipeItems.lua` is a fallback lookup from recipe item IDs to crafting spell IDs for tooltip data that omits the spell.
- `Profit.lua` reads Auctionator's public v1 API and computes the per-craft estimate.
- `Tooltip.lua` adds and formats the row through Blizzard's tooltip callbacks.

The fallback index is derived from `Data/Recipes.lua` in [ForeverRecipes 2.9.1](https://www.curseforge.com/wow/addons/forever-recipes) by Ismail and the ForeverRecipes contributors, © 2026. The upstream data combines WoW Forever client observations with reference facts from [CMaNGOS Classic DB](https://github.com/cmangos/classic-db), including work by the [upstream contributors](https://github.com/cmangos/classic-db/blob/master/AUTHORS), Zero Project, and MaNGOS Foundation. The index stores only item and spell IDs. Regenerate it with `Tools\Update-RecipeItems.ps1 -SourcePath <path-to-ForeverRecipes\Data\Recipes.lua>`.

The source is licensed under GPL-3.0-only. See `LICENSE.md` for the full license.
