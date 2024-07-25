#Docker Hubからruby:3.2.2のイメージをプルする
FROM ruby:3.2.2

#debian系のためapt-getを使用してnode.jsとyarnをインストール
RUN apt-get update -qq
RUN curl -fsSL https://deb.nodesource.com/setup_lts.x | bash - \
&& apt-get install -y nodejs
RUN npm install --global yarn

#docker内の作業ディレクトリを作成＆設定
WORKDIR /slack_reminder/slack_reminder

RUN gem update --system
RUN gem install bundler -v 2.5.5
RUN bundle config set --local path vendor/bundle
RUN gem install foreman

#railsを起動する
CMD ["./bin/dev"]

# docker-compose build
# docker-compose run --rm web bundle install
# docker-compose run --rm web yarn install --frozen-lockfile
# docker-compose up
