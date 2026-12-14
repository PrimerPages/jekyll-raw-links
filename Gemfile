source "https://rubygems.org"

gemspec

gem "jekyll", ENV.fetch("JEKYLL_VERSION") if ENV.key?("JEKYLL_VERSION")

group :test do
  # Liquid 4 loads bigdecimal, which stopped being a default gem in Ruby 3.4.
  gem "bigdecimal"
  gem "minitest", "~> 5.0"
  gem "rake", "~> 13.0"
end
