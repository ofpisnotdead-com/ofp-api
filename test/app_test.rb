# frozen_string_literal: true

require 'minitest/autorun'
require 'rack/test'
require 'rack/lint'
require 'socket'
require_relative '../app'

class AppTest < Minitest::Test
  include Rack::Test::Methods

  STATUS = '\\gamename\\opflashr\\hostname\\Test\\numplayers\\1\\player_0\\Bob\\team_0\\West\\score_0\\3\\deaths_0\\1\\final\\\\queryid\\1.1'

  Servers = Struct.new(:addresses) do
    def include?(address) = addresses.include?(address)
  end

  def setup
    @game = UDPSocket.new
    @game.bind('127.0.0.1', 0)
    @query_port = @game.addr[1]
    @servers = Servers.new(["127.0.0.1:#{@query_port - 1}"])
  end

  def teardown
    @game.close
  end

  def app
    Rack::Lint.new(App.new(@servers))
  end

  def answer_once
    Thread.new do
      _, sender = @game.recvfrom(64)
      @game.send(STATUS, 0, sender[3], sender[1])
    end
  end

  def json = JSON.parse(last_response.body)

  def test_queries_a_listed_server
    thread = answer_once
    get "/127.0.0.1:#{@query_port - 1}"
    thread.join(5)

    assert_equal 200, last_response.status
    assert_equal '*', last_response.headers['access-control-allow-origin']
    assert_equal 'Test', json['hostname']
    assert_equal [{ 'player' => 'Bob', 'team' => 'West', 'score' => '3', 'deaths' => '1' }], json['players']
  end

  def test_rejects_a_server_that_is_not_listed
    get '/10.43.0.10:52'

    assert_equal 400, last_response.status
    assert_equal 'unknown server', json['error']
  end

  def test_rejects_an_invalid_address
    get '/127.0.0.1:abc'

    assert_equal 400, last_response.status
    assert_equal 'invalid address', json['error']
  end

  def test_times_out_when_the_server_does_not_answer
    get "/127.0.0.1:#{@query_port - 1}?timeout=0.2"

    assert_equal 400, last_response.status
    assert_equal 'timeout', json['error']
  end

  def test_health
    get '/healthz'

    assert_equal 200, last_response.status
  end
end
