# frozen_string_literal: true

require 'net/http'

class ServerList
  def initialize(url, ttl: 60)
    @uri = URI(url)
    @ttl = ttl
    @servers = nil
    @fetched_at = nil
    @mutex = Mutex.new
  end

  def include?(address)
    servers&.include?(address)
  end

  private

  def servers
    @mutex.synchronize do
      refresh if @fetched_at.nil? || now - @fetched_at > @ttl
      @servers
    end
  end

  def refresh
    response = Net::HTTP.get_response(@uri)
    @servers = response.body.split.to_set if response.is_a?(Net::HTTPSuccess)
  rescue StandardError
    nil
  ensure
    @fetched_at = now
  end

  def now
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end
end
