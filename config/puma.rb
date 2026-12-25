# frozen_string_literal: true

port Integer(ENV.fetch('PORT', '8080'))
threads 1, Integer(ENV.fetch('PUMA_THREADS', '16'))
workers 0
