# frozen_string_literal: true

require_relative 'app'

run App.new(ServerList.new(ENV.fetch('MASTER_SERVERS_URL', 'https://master.ofpisnotdead.com/servers.txt')))
