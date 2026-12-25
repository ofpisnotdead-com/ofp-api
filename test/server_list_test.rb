# frozen_string_literal: true

require 'minitest/autorun'
require 'socket'
require_relative '../server_list'

class ServerListTest < Minitest::Test
  def serve(body)
    server = TCPServer.new('127.0.0.1', 0)
    thread = Thread.new do
      client = server.accept
      client.gets
      client.write("HTTP/1.1 200 OK\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
      client.close
    end
    [server, thread]
  end

  def test_reads_the_master_list
    server, thread = serve("1.2.3.4:2302\n5.6.7.8:2402\n")
    list = ServerList.new("http://127.0.0.1:#{server.addr[1]}/servers.txt")

    assert_includes list, '5.6.7.8:2402'
    refute_includes list, '5.6.7.8:2302'
    thread.join
    server.close
  end

  def test_allows_nothing_when_the_list_is_unreachable
    list = ServerList.new('http://127.0.0.1:1/servers.txt')

    refute_includes list, '1.2.3.4:2302'
  end
end
