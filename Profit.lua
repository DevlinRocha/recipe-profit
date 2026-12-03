local addonName, addon = ...

local itemBind = Enum.ItemBind
local untradeableBindings = {
    [itemBind.OnAcquire] = true,
    [itemBind.Quest] = true,
    [itemBind.ToWoWAccount] = true,
    [itemBind.ToBnetAccount] = true,
    [itemBind.ToBnetAccountUntilEquipped] = true,
}

local function GetUnitPrice(itemID)
    local price = Auctionator.API.v1.GetAuctionPriceByItemID(addonName, itemID)
    if type(price) == "number" and price > 0 then
        return price
    end
end

local function GetRequiredSlotCost(slot)
    if slot.quantityRequired == 0 then
        return 0
    end
    if #slot.reagents > 1 then
        return nil, "reagentChoice"
    end

    local reagent = slot.reagents[1]
    if not reagent or not reagent.itemID or reagent.itemID <= 0 then
        return nil, "untradeableReagent"
    end
    local unitPrice = GetUnitPrice(reagent.itemID)
    if not unitPrice then
        return nil, "missingPrice"
    end
    return unitPrice * slot.quantityRequired
end

local function GetReagentCost(slots)
    local total = 0
    for _, slot in ipairs(slots) do
        if slot.required then
            local cost, reason = GetRequiredSlotCost(slot)
            if cost == nil then
                return nil, reason
            end
            total = total + cost
        end
    end
    return total
end

function addon.GetProfit(schematic)
    local outputID = schematic.outputItemID
    if not outputID or outputID <= 0 then
        return nil, "untradeableOutput"
    end
    if schematic.quantityMin <= 0 then
        return nil, "recipeUnavailable"
    end

    local bindType = select(14, C_Item.GetItemInfo(outputID))
    if untradeableBindings[bindType] then
        return nil, "untradeableOutput"
    end

    local outputPrice = GetUnitPrice(outputID)
    if not outputPrice then
        return nil, "missingPrice"
    end
    local reagentCost, reason = GetReagentCost(schematic.reagentSlotSchematics)
    if reagentCost == nil then
        return nil, reason
    end

    -- Use the guaranteed batch size for recipes with a variable yield.
    return outputPrice * schematic.quantityMin - reagentCost
end
