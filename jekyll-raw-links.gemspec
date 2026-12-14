# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name = "jekyll-raw-links"
  spec.version = "0.1.0"
  spec.authors = ["Allison Thackston"]
  spec.summary = "Turn ./ links in Jekyll Markdown into commit-pinned GitHub raw links."
  spec.homepage = "https://github.com/PrimerPages/jekyll-raw-links"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 2.7"
  spec.files = ["lib/jekyll-raw-links.rb", "README.md", "LICENSE.txt"]
  spec.add_dependency "jekyll", ">= 4.2", "< 5"
  spec.add_dependency "nokogiri", "~> 1.15", ">= 1.15.5"
end
