fx_version 'cerulean'
game 'gta5'

lua54 'yes'

author 'XsprayGoD'
version '1.1.0'
description 'Script that allows to revive a players and recall if the revivingtime gets over with player card'

shared_scripts {
    'config.lua',
    '@es_extended/imports.lua',
    '@es_extended/locale.lua',
    '@ox_lib/init.lua',
    '@oxmysql/lib/MySQL.lua'
}
client_script 'client.lua'
server_script 'server.lua'
server_script 'callback_handler.lua'
