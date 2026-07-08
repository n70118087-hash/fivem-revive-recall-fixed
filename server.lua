ESX = exports["es_extended"]:getSharedObject()

RegisterNetEvent('group:notifyDeath')
AddEventHandler('group:notifyDeath', function(deadPlayerJob, deadPlayerCoords)
    local src = source
    TriggerClientEvent('group:showRevivePrompt', -1, deadPlayerJob, deadPlayerCoords, src)
end)

RegisterNetEvent('group:revivePlayer')
AddEventHandler('group:revivePlayer', function(targetPlayerId)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local targetPlayer = ESX.GetPlayerFromId(targetPlayerId)

    if xPlayer and targetPlayer then
        if xPlayer.getJob().name == targetPlayer.getJob().name then
            TriggerClientEvent("revi", xPlayer.source)
            local revivingInProgress = true
            local revived = false

            Citizen.CreateThread(function()
                Citizen.Wait(5000)
                if revivingInProgress then
                    if GetEntityHealth(GetPlayerPed(src)) > 0 then
                        TriggerClientEvent('esx_ambulancejob:revive', targetPlayerId)
                        --TriggerClientEvent('wasabi_ambulance:revive', targetPlayerId)
                        print("Successfully revived")
                        revived = true
                        TriggerClientEvent('SY_Notify:Alert', src, "NICE", "You revived your teammate!", 5000, 'success')
                    else
                        TriggerClientEvent('SY_Notify:Alert', src, "FAILED", "Revive cancelled because you died.", 5000,
                            'error')
                    end
                end
            end)

            Citizen.CreateThread(function()
                while revivingInProgress do
                    Citizen.Wait(500)
                    if GetEntityHealth(GetPlayerPed(src)) <= 0 then
                        revivingInProgress = false
                        TriggerClientEvent('SY_Notify:Alert', src, "FAILED", "You died. Revive cancelled.", 5000, 'error')
                    end
                end
            end)
        else
            TriggerClientEvent('SY_Notify:Alert', src, "OOMFI", "You can only revive teammates with the same job.", 5000,
                'error')
        end
    end
end)

local processedDrops = {} 

RegisterNetEvent('group:dropPokemonCard')
AddEventHandler('group:dropPokemonCard', function(coords, playerId)
    local dropKey = ('%s:%s'):format(playerId, coords)

    if processedDrops[dropKey] then
        print("Duplicate drop prevented for player:", playerId, "at", coords)
        return 
    end
    processedDrops[dropKey] = true
    print(('Triggered dropPokemonCard at %s by player %s'):format(coords, playerId))
    exports.ox_inventory:CustomDrop(
        'pokemon', 
        {
            { 'pokemon_card', 1, { playerId = playerId } }  
        },
        coords, 5, 10000, nil, `mc_crate`
    )
    TriggerClientEvent('chat:addMessage', -1, {
        args = { "System", "A Pokémon card has been dropped at the location!" }
    })
    SetTimeout(15000, function()
        processedDrops[dropKey] = nil
    end)
end)

RegisterServerEvent('useReviveCard')
AddEventHandler('useReviveCard', function()
    local slotIds = exports.ox_inventory:GetSlotIdsWithItem(source, 'pokemon_card')
    if not slotIds or #slotIds == 0 then
        TriggerClientEvent('chat:addMessage', source, {
            args = { "System", "You don't have any Pokémon cards to use." }
        })
        return
    end
    local yPlayer = ESX.GetPlayerFromId(source) 
    local playerCoords = yPlayer.getCoords()
    for _, slot in ipairs(slotIds) do
        local itemSlot = exports.ox_inventory:GetSlot(source, slot)
        if itemSlot.metadata and itemSlot.metadata.playerId then
            local playerId = itemSlot.metadata.playerId
            local xPlayer = ESX.GetPlayerFromId(playerId)
            if xPlayer then
                MySQL.single('SELECT is_dead FROM users WHERE identifier = ? LIMIT 1', { xPlayer.identifier }, function(row)
                    if row and row.is_dead then
                        yPlayer.removeInventoryItem('pokemon_card', 1)
                        TriggerClientEvent('esx_ambulancejob:revive', playerId)
                        --TriggerClientEvent('wasabi_ambulance:revive', playerId)
                        Wait(1000)
                        TriggerClientEvent('flight:spawnAndFly', playerId, playerCoords.x, playerCoords.y, playerCoords.z)
                        TriggerClientEvent('chat:addMessage', -1, {
                            args = { "System", "Player " .. playerId .. " has been revived using a Pokémon card and placed into a flight!" }
                        })
                    else
                        TriggerClientEvent('chat:addMessage', source, {
                            args = { "System", "Player " .. playerId .. " is not dead and cannot be revived." }
                        })
                    end
                end)
            else
                print("Error: Player with ID " .. playerId .. " not found.")
            end
        end
    end
end)
