ESX = exports["es_extended"]:getSharedObject()

local revivingInProgress = false

AddEventHandler('esx:onPlayerDeath', function(data)
    Wait(2000)
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local xPlayer = ESX.GetPlayerData()

    if xPlayer and xPlayer.job then
        TriggerServerEvent('group:notifyDeath', xPlayer.job.name, playerCoords)
    end
end)

RegisterNetEvent('flight:spawnAndFly')
AddEventHandler('flight:spawnAndFly', function(playerX, playerY, playerZ)
    local playerPed = PlayerPedId()
    local coords = vector3(playerX, playerY, playerZ)
    local rHeading = math.random(0, 360) + 0.0
    local planeSpawnDistance = 400.0
    local theta = (rHeading / 180.0) * math.pi
    local rPlaneSpawn = vector3(coords.x, coords.y, coords.z) -
        vector3(math.cos(theta) * planeSpawnDistance, math.sin(theta) * planeSpawnDistance, -10.0)
    local dx = coords.x - rPlaneSpawn.x
    local dy = coords.y - rPlaneSpawn.y
    local heading = GetHeadingFromVector_2d(dx, dy)
    local modelHash = GetHashKey("luxor")
    RequestModel(modelHash)
    while not HasModelLoaded(modelHash) do
        Wait(0)
    end
    local aircraft = CreateVehicle(modelHash, rPlaneSpawn.x, rPlaneSpawn.y, rPlaneSpawn.z + 200, heading, true, true)
    if DoesEntityExist(aircraft) then
        SetPedIntoVehicle(playerPed, aircraft, 1)
        local pilotPed = CreatePedInsideVehicle(aircraft, 26, GetHashKey("s_m_m_pilot_02"), -1, true, false)
        SetVehicleEngineOn(aircraft, true, true, false)
        SetVehicleForwardSpeed(aircraft, 150.0)
        TaskVehicleDriveToCoordLongrange(pilotPed, aircraft, coords.x, coords.y, coords.z, 150.0, 786603, 10.0)
        GiveWeaponToPed(playerPed, GetHashKey("GADGET_PARACHUTE"), 1, false, true)
        SetPedComponentVariation(playerPed, 5, 8, 0, 0)
        if HasPedGotWeapon(playerPed, GetHashKey("GADGET_PARACHUTE"), false) then
            print("Parachute equipped and ready.")
        else
            print("Failed to equip parachute.")
        end
        TriggerEvent("chat:addMessage", { args = { "Info", "You are equipped with a parachute! Jump safely." } })
    else
        print("Failed to spawn the vehicle.")
    end
    SetModelAsNoLongerNeeded(modelHash)
end)

local createdTargetss = {}
local reviveTimers = {}

RegisterNetEvent('group:showRevivePrompt')
AddEventHandler('group:showRevivePrompt', function(job, coords, playerId, revivedped)
    local xPlayer = ESX.GetPlayerData()
    local playerPed = PlayerPedId()
    if xPlayer.job and xPlayer.job.name == job and not IsEntityDead(playerPed) then
        if not createdTargetss[playerId] then
            print("Creating a new target zone for player:", playerId)


            local id = exports.ox_target:addBoxZone({
                coords = vector3(coords.x, coords.y, coords.z),
                size = vector3(3.0, 3.0, 3.0),
                drawSprite = true,
                options = {
                    {
                        name = "target",
                        event = "trigger",
                        icon = "fa-solid fa-heart",
                        label = "Revive Player",
                        playerId = playerId
                    }
                }
            })
            createdTargetss[playerId] = { id = id, coords = coords, revived = revivedped }
            reviveTimers[playerId] = Citizen.SetTimeout(10000, function()
                if createdTargetss[playerId] then
                    print("Time's up! Removing target zone for player:", playerId)
                    TriggerEvent('remove', { playerId = playerId })
                    local deadPlayerPed = GetPlayerPed(GetPlayerFromServerId(playerId))
                    if IsEntityDead(deadPlayerPed) then
                        print("Timeout reached, player is dead. Dropping card and teleporting player:", playerId)
                        SetEntityCoords(deadPlayerPed, -3051.8887, 88.0866, 12.8186, false, false, false, true)
                        Citizen.Wait(2000)
                        TriggerServerEvent('group:dropPokemonCard', coords, playerId)
                        TriggerServerEvent('fivem:playerDied', playerId)
                    else
                        print("Timeout reached but player is not dead. No card drop triggered for player:", playerId)
                    end
                    
                    --TriggerServerEvent('group:dropPokemonCard', coords, playerId)
                end
            end)
        else
            print("Zone already exists for player:", playerId)
        end
    end
end)

RegisterNetEvent('remove')
AddEventHandler('remove', function(data)
    local playerId = data.playerId
    if createdTargetss[playerId] then
        exports.ox_target:removeZone(createdTargetss[playerId].id)
        createdTargetss[playerId] = nil
        if reviveTimers[playerId] then
            Citizen.SetTimeout(reviveTimers[playerId], function() end)
            reviveTimers[playerId] = nil
        end
    end
end)

RegisterNetEvent('trigger')
AddEventHandler('trigger', function(data)
    local playerId = data.playerId
    print(data.playerId)
    if createdTargetss[playerId] then
        print("Reviving player and removing zone for:", playerId)
        TriggerServerEvent('group:revivePlayer', playerId)
        TriggerEvent("remove", data)
        if reviveTimers[playerId] then
            Citizen.SetTimeout(reviveTimers[playerId], function() end)
            reviveTimers[playerId] = nil
        end
    else
        print("No target found for player:", playerId)
    end
end)

RegisterNetEvent("revi")
AddEventHandler("revi", function()
    lib.progressCircle({
                duration = 5000, 
                label = 'Reviving in progress',
                useWhileDead = false,
                canCancel = false,
                disable = {
                    car = true,
                },
                anim = {
                    dict = 'mini@cpr@char_a@cpr_str',
                    clip = 'cpr_success'
                },
                onCancel = function()
                    revivingInProgress = false
                end
            })

    revivingInProgress = true

    Citizen.CreateThread(function()
        while revivingInProgress do
            Citizen.Wait(500)

            if IsEntityDead(PlayerPedId()) then
                revivingInProgress = false
                lib.notify({ title = 'Revive Cancelled', description = 'The reviving player has died.', type = 'error' })
                break
            end
        end
    end)
end)

local reviveStations = {
    { coords = vector3(-2027.9937, -479.3694, 11.8235)}
}

Citizen.CreateThread(function()
    for _, station in pairs(reviveStations) do
        exports.ox_target:addBoxZone({
            coords = station.coords,
            size = vector3(3.0, 3.0, 3.0),
            drawSprite = true,
            options = {
                {
                    name = 'recall_station',
                    label = 'Use Revive Cards',
                    icon = 'fas fa-heart',
                    onSelect = function()
                        
                        TriggerServerEvent('useReviveCard')
                    end
                }
            }
        })
    end
end)

AddEventHandler('esx:onPlayerDeath', function()
    if revivingInProgress then
        revivingInProgress = false
        lib.notify({ title = 'Revive Cancelled', description = 'The reviving player has died.', type = 'error' })
    end
end)
