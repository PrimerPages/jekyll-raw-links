# frozen_string_literal: true

require "jekyll"
require "nokogiri"
require "open3"
require "uri"

module Jekyll
  module RawLinks
    PATH_PARSER = URI::RFC2396_Parser.new

    module RelativeLinksCompatibility
      private

      def replaceable_link?(path)
        !path&.start_with?("./") && super
      end
    end

    def self.git(directory, *args)
      output, _, status = Open3.capture3("git", "-C", directory, *args)
      output.delete_suffix("\n") if status.success?
    rescue Errno::ENOENT
      nil
    end

    def self.rewrite(page)
      source = page.site.source
      path = page.is_a?(Jekyll::Document) ? page.path : page.relative_path
      markdown = page.site.find_converter_instance(Jekyll::Converters::Markdown)
      return unless markdown.matches(File.extname(path))

      repo = [ENV["RAW_LINK_REPOSITORY"], ENV["GITHUB_REPOSITORY"], page.site.config["repository"]]
        .find { |value| value.is_a?(String) && !value.strip.empty? }
      return unless repo&.match?(%r{\A[\w-]+/[\w.-]+\z})

      html = Nokogiri::HTML.fragment(page.content)
      links = html.css('a[href^="./"]')
      return if links.empty?

      git_source = ENV["RAW_LINK_SOURCE"] || source
      root = git(git_source, "rev-parse", "--show-toplevel")
      sha = git(root, "rev-parse", "--verify", "HEAD") if root
      return unless sha

      base = File.dirname(File.expand_path(path.delete_prefix("#{source}/"), File.realpath(git_source)))
      changed = false
      links.each do |link|
        target, suffix = link["href"].split(/(?=[?#])/, 2)
        target = PATH_PARSER.unescape(target)
        next unless target.valid_encoding? && !target.include?("\0") && !target.end_with?("/")

        file = File.expand_path(target, base)
        next unless file.start_with?("#{root}/")

        relative = file.delete_prefix("#{root}/")
        next unless git(root, "cat-file", "-t", "#{sha}:#{relative}") == "blob"

        encoded = relative.split("/").map { |part| URI.encode_www_form_component(part).gsub("+", "%20") }.join("/")
        link["href"] = "https://raw.githubusercontent.com/#{repo}/#{sha}/#{encoded}#{suffix}"
        changed = true
      end
      page.content = html.to_html if changed
    end
  end
end

Jekyll::Hooks.register :site, :post_read do
  if defined?(JekyllRelativeLinks::Generator)
    JekyllRelativeLinks::Generator.prepend(Jekyll::RawLinks::RelativeLinksCompatibility)
  end
end

Jekyll::Hooks.register [:pages, :documents], :post_convert do |page|
  Jekyll::RawLinks.rewrite(page)
end
