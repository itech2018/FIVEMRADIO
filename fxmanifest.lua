fx_version 'cerulean'
game 'gta5'

author 'OpenAI Codex'
description 'Simple FiveM radio system using Mumble natives'
version '1.1.0'

lua54 'yes'

ui_page 'nui/index.html'

files {
    'nui/index.html',
    'nui/script.js',
    'webpanel/index.html',
    'webpanel/style.css',
    'webpanel/app.js'
}

shared_scripts {
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    'server.lua'
}
