local playerChannels = {}

local function clamp(value, min, max)
    return math.min(math.max(value, min), max)
end

local function normalizeChannel(channel)
    if not channel then
        return 0
    end

    local num = tonumber(channel)
    if not num then
        return 0
    end

    if num == 0 then
        return 0
    end

    return clamp(math.floor(num), Config.MinChannel, Config.MaxChannel)
end

local function setPlayerChannel(source, channel)
    if channel == 0 then
        playerChannels[source] = nil
    else
        playerChannels[source] = channel
    end
end

local function buildChannelSnapshot()
    local channels = {}
    for source, channel in pairs(playerChannels) do
        local name = GetPlayerName(source) or ('Player %s'):format(source)
        channels[channel] = channels[channel] or {}
        table.insert(channels[channel], {
            id = source,
            name = name
        })
    end

    return channels
end

local function isAuthorized(request)
    if not Config.ExternalAccess.Enabled then
        return false, 'External access disabled'
    end

    local token = Config.ExternalAccess.Token
    if not token or token == '' then
        return false, 'Missing token'
    end

    local header = request.headers and (request.headers['authorization'] or request.headers['Authorization'])
    if header and header:match('^Bearer%s+') then
        local provided = header:gsub('^Bearer%s+', '')
        if provided == token then
            return true
        end
    end

    local query = request.query or {}
    if query.token and query.token == token then
        return true
    end

    return false, 'Unauthorized'
end

local function respondJson(response, status, payload)
    response.writeHead(status, { ['Content-Type'] = 'application/json' })
    response.send(json.encode(payload))
end

local function respondHtml(response, body)
    response.writeHead(200, { ['Content-Type'] = 'text/html; charset=utf-8' })
    response.send(body)
end

local function respondStatic(response, contentType, body)
    response.writeHead(200, { ['Content-Type'] = contentType })
    response.send(body)
end

local function handleChannels(response)
    if not Config.ExternalAccess.AllowChannelQuery then
        respondJson(response, 403, { error = 'Channel query disabled' })
        return
    end

    respondJson(response, 200, { channels = buildChannelSnapshot() })
end

local function handleBroadcast(request, response)
    if not Config.ExternalAccess.AllowBroadcast then
        respondJson(response, 403, { error = 'Broadcast disabled' })
        return
    end

    local payload = json.decode(request.body or '{}') or {}
    local channel = normalizeChannel(payload.channel)
    local message = payload.message
    local sourceName = payload.source or 'External'

    if channel == 0 or type(message) ~= 'string' or message == '' then
        respondJson(response, 400, { error = 'Invalid channel or message' })
        return
    end

    local recipients = {}
    for playerId, playerChannel in pairs(playerChannels) do
        if playerChannel == channel then
            TriggerClientEvent('fivemradio:externalMessage', playerId, sourceName, message)
            table.insert(recipients, playerId)
        end
    end

    respondJson(response, 200, { channel = channel, recipients = recipients })
end

local function handleVoiceBroadcast(request, response)
    if not Config.ExternalAccess.AllowVoiceBroadcast then
        respondJson(response, 403, { error = 'Voice broadcast disabled' })
        return
    end

    local payload = json.decode(request.body or '{}') or {}
    local channel = normalizeChannel(payload.channel)
    local url = payload.url
    local sourceName = payload.source or 'External'
    local volume = tonumber(payload.volume)

    if channel == 0 or type(url) ~= 'string' or url == '' then
        respondJson(response, 400, { error = 'Invalid channel or url' })
        return
    end

    local safeVolume = nil
    if volume then
        safeVolume = clamp(volume, 0.0, 1.0)
    end

    local recipients = {}
    for playerId, playerChannel in pairs(playerChannels) do
        if playerChannel == channel then
            TriggerClientEvent('fivemradio:externalVoice', playerId, sourceName, url, safeVolume)
            table.insert(recipients, playerId)
        end
    end

    respondJson(response, 200, { channel = channel, recipients = recipients })
end

local function handleForceChannel(request, response)
    if not Config.ExternalAccess.AllowForceChannel then
        respondJson(response, 403, { error = 'Force channel disabled' })
        return
    end

    local payload = json.decode(request.body or '{}') or {}
    local target = tonumber(payload.playerId)
    local channel = normalizeChannel(payload.channel)

    if not target or (channel == 0 and payload.channel ~= 0) then
        respondJson(response, 400, { error = 'Invalid payload' })
        return
    end

    if not GetPlayerName(target) then
        respondJson(response, 404, { error = 'Player not found' })
        return
    end

    TriggerClientEvent('fivemradio:forceChannel', target, channel)
    setPlayerChannel(target, channel)

    respondJson(response, 200, { playerId = target, channel = channel })
end

local function handlePanel(request, response, basePath)
    if not Config.ExternalAccess.WebPanelEnabled then
        respondJson(response, 403, { error = 'Web panel disabled' })
        return
    end

    local subPath = request.path:gsub('^' .. basePath .. '/panel', '')
    if subPath == '' or subPath == '/' then
        respondHtml(response, LoadResourceFile(GetCurrentResourceName(), 'webpanel/index.html'))
        return
    end

    if subPath == '/style.css' then
        respondStatic(response, 'text/css; charset=utf-8', LoadResourceFile(GetCurrentResourceName(), 'webpanel/style.css'))
        return
    end

    if subPath == '/app.js' then
        respondStatic(response, 'application/javascript; charset=utf-8', LoadResourceFile(GetCurrentResourceName(), 'webpanel/app.js'))
        return
    end

    respondJson(response, 404, { error = 'Panel asset not found' })
end

RegisterNetEvent('fivemradio:setChannel', function(channel)
    local source = source
    local normalized = normalizeChannel(channel)
    setPlayerChannel(source, normalized)
end)

AddEventHandler('playerDropped', function()
    playerChannels[source] = nil
end)

SetHttpHandler(function(request, response)
    local basePath = Config.ExternalAccess.BasePath or ''
    if basePath == '' then
        basePath = '/fivemradio'
    end

    if not request.path or not request.path:find(basePath, 1, true) then
        response.writeHead(404)
        response.send('Not found')
        return
    end

    if request.path:find(basePath .. '/panel', 1, true) then
        handlePanel(request, response, basePath)
        return
    end

    local ok, authMessage = isAuthorized(request)
    if not ok then
        respondJson(response, 401, { error = authMessage })
        return
    end

    if request.method == 'GET' and request.path == (basePath .. '/channels') then
        handleChannels(response)
        return
    end

    if request.method == 'POST' and request.path == (basePath .. '/broadcast') then
        handleBroadcast(request, response)
        return
    end

    if request.method == 'POST' and request.path == (basePath .. '/broadcast-voice') then
        handleVoiceBroadcast(request, response)
        return
    end

    if request.method == 'POST' and request.path == (basePath .. '/force-channel') then
        handleForceChannel(request, response)
        return
    end

    respondJson(response, 404, { error = 'Unknown endpoint' })
end)
