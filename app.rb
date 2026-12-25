# frozen_string_literal: true

require 'rack'
require 'json'
require 'ipaddr'
require 'socket'
require 'resolv'
require 'timeout'
require_relative 'server_list'

TIMEOUT_LIMIT = (0.1..5)

def query_server(ip, port, timeout)
  socket = UDPSocket.new
  socket.connect(ip, port)
  started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  socket.send('\\status\\', 0)
  raise Timeout::Error unless socket.wait_readable(timeout)

  # TODO: check if all data are received
  data, = socket.recvfrom(4096)
  replied_in = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
  parse_status(data, replied_in)
ensure
  socket&.close
end

def parse_status(data, replied_in)
  # encode strange player/server names
  data = data.encode('utf-8', invalid: :replace, undef: :replace).split('\\')
  data.delete_at(0)
  raw_data = data[0..(data.index('final') - 1)].each_slice(2).to_a.to_h
  raw_data['players'] = []
  raw_data['replied_in'] = replied_in

  (0..1000).each do |i|
    break unless raw_data.key?("player_#{i}")

    player = {}
    %w[player team score deaths].each do |info|
      player[info] = raw_data.delete("#{info}_#{i}")
    end
    raw_data['players'] << player
  end

  raw_data
end

class App
  HEADERS = {
    'access-control-allow-origin' => '*',
    'content-type' => 'application/json'
  }.freeze

  def initialize(servers)
    @servers = servers
  end

  def call(env)
    return [200, { 'content-type' => 'text/plain' }, ["ok\n"]] if env['PATH_INFO'] == '/healthz'

    ip, port = address(env['PATH_INFO'])
    return error('unknown server') unless @servers.include?("#{ip}:#{port}")

    [200, HEADERS.dup, [query_server(ip, port + 1, timeout(env['QUERY_STRING'])).to_json]]
  rescue ArgumentError, TypeError, Resolv::ResolvError
    error('invalid address')
  rescue Timeout::Error
    error('timeout')
  rescue StandardError
    [500, HEADERS.dup, [{ 'error' => 'server error' }.to_json]]
  end

  private

  def address(path)
    host, port = path.delete('/').split(':')
    ip = IPAddr.new(Resolv.getaddress(host)).to_s
    [ip, Integer(port)]
  end

  def timeout(query_string)
    value = Array(Rack::Utils.parse_query(query_string.to_s)['timeout']).first.to_f
    TIMEOUT_LIMIT.include?(value) ? value : 2
  end

  def error(message)
    [400, HEADERS.dup, [{ 'error' => message }.to_json]]
  end
end
