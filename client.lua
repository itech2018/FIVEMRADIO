local currentChannel = 0
local currentVolume = Config.DefaultVolume
local radioEnabled = false

local function notify(message)
    TriggerEvent('chat:addMessage', {
        color = { 90, 160, 255 },
        args = { '[Radio]', message }
    })
end

local function clamp(value, min, max)
    return math.min(math.max(value, min), max)
end

local function setRadioState(enabled)
    radioEnabled = enabled
    MumbleSetRadioActive(enabled)
    if not enabled then
        MumbleSetRadioChannel(0)
    end
end

local function updateServerChannel()
    TriggerServerEvent('fivemradio:setChannel', currentChannel)
end

local function setRadioChannel(channel)
    if channel == 0 then
        currentChannel = 0
        setRadioState(false)
        updateServerChannel()
        notify('Radio turned off.')
        return
    end

    local validated = clamp(channel, Config.MinChannel, Config.MaxChannel)
    currentChannel = validated
    setRadioState(true)
    MumbleSetRadioChannel(validated)
    MumbleSetRadioChannelVolume(validated, currentVolume)
    updateServerChannel()
    notify(('Joined radio channel %d.'):format(validated))
end

local function setRadioVolume(volume)
    currentVolume = clamp(volume, 0.0, 1.0)
    if currentChannel ~= 0 then
        MumbleSetRadioChannelVolume(currentChannel, currentVolume)
    end

    notify(('Radio volume set to %.0f%%.'):format(currentVolume * 100))
end

RegisterNetEvent('fivemradio:externalMessage', function(sourceName, message)
    local display = ('[Dispatch] %s'):format(message)
    if sourceName and sourceName ~= '' then
        display = ('[Dispatch:%s] %s'):format(sourceName, message)
    end

    notify(display)
end)

RegisterNetEvent('fivemradio:externalVoice', function(sourceName, url, volume)
    if type(url) ~= 'string' or url == '' then
        return
    end

    local display = '[Dispatch] Voice broadcast started.'
    if sourceName and sourceName ~= '' then
        display = ('[Dispatch:%s] Voice broadcast started.'):format(sourceName)
    end

    SendNUIMessage({
        type = 'playVoice',
        url = url,
        volume = volume or currentVolume
    })
    notify(display)
end)

RegisterNetEvent('fivemradio:forceChannel', function(channel)
    setRadioChannel(channel)
end)

RegisterCommand('radio', function(_, args)
    local channel = tonumber(args[1])
    if not channel then
        notify('Usage: /radio [channel]')
        return
    end

    setRadioChannel(math.floor(channel))
end, false)

RegisterCommand('radiooff', function()
    setRadioChannel(0)
end, false)

RegisterCommand('radiovol', function(_, args)
    local step = tonumber(args[1])
    if not step then
        notify('Usage: /radiovol [0.0-1.0]')
        return
    end

    setRadioVolume(step)
end, false)

RegisterCommand('radiotoggle', function()
    if radioEnabled then
        setRadioChannel(0)
    else
        local channel = currentChannel
        if channel == 0 then
            channel = Config.DefaultChannel
        end

        setRadioChannel(channel)
    end
end, false)

RegisterKeyMapping('radiotoggle', 'Toggle radio on/off', 'keyboard', 'GRAVE')

AddEventHandler('onClientResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then
        return
    end

    setRadioState(false)
    updateServerChannel()
    notify(('Radio ready. Default channel is %d.'):format(Config.DefaultChannel))
end)
