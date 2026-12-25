FROM docker.io/library/ruby:3.4-slim AS build
# hadolint ignore=DL3008
RUN apt-get update \
 && apt-get install -y --no-install-recommends build-essential \
 && rm -rf /var/lib/apt/lists/*
ENV BUNDLE_DEPLOYMENT=1 BUNDLE_WITHOUT=development:test BUNDLE_PATH=/usr/local/bundle
WORKDIR /app
COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4 && rm -rf /usr/local/bundle/cache

FROM docker.io/library/ruby:3.4-slim
ENV BUNDLE_DEPLOYMENT=1 BUNDLE_WITHOUT=development:test BUNDLE_PATH=/usr/local/bundle
RUN useradd --uid 1000 --user-group --no-create-home --shell /usr/sbin/nologin app
WORKDIR /app
COPY --from=build /usr/local/bundle /usr/local/bundle
COPY Gemfile Gemfile.lock config.ru app.rb server_list.rb ./
COPY config config/
RUN chmod -R a+rX /app
USER 1000:1000
EXPOSE 8080
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
