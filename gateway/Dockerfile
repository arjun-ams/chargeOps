FROM ruby:4.0-slim
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential libssl-dev pkg-config && \
    rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY Gemfile Gemfile.lock ./
RUN bundle install
COPY . .
CMD ["bundle", "exec", "falcon", "serve", "--bind", "http://0.0.0.0:9000", "--count", "1"]
