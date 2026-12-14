# frozen_string_literal: true

require "fileutils"
require "jekyll"
require "minitest/autorun"
require "nokogiri"
require "open3"
require "tmpdir"

class TestRawLinks < Minitest::Test
  def setup
    @root = Dir.mktmpdir("jekyll-raw-links")
    @checkout = File.join(@root, "checkout")
    @source = File.join(@checkout, "site")
    @destination = File.join(@root, "output")
    @repository_env = %w[RAW_LINK_REPOSITORY GITHUB_REPOSITORY].to_h { |key| [key, ENV.delete(key)] }

    FileUtils.mkdir_p(@source)
    write("_config.yml", <<~YAML)
      plugins:
        - jekyll-raw-links
      repository: example/project
      collections_dir: content
      collections:
        examples:
          output: true
    YAML
  end

  def teardown
    @repository_env.each { |key, value| ENV[key] = value }
    FileUtils.remove_entry(@root)
  end

  def test_rewrites_only_links_to_repository_blobs
    write("index.md", <<~MARKDOWN)
      ---
      layout: default
      ---
      [Action](./action.yml)
      [Script](./scripts/my%20script%2B%23.sh?format=raw&download=1#usage)
      [Unicode](./scripts/caf%C3%A9+.sh)
      [License](./../LICENSE)
      [Docs](docs.md)
      [Website](https://example.com)
      [Section](#installation)
      [Missing](./missing)
      [Directory](./scripts)
      [Outside](./../../checkout-extra/file)
      [Invalid](./bad%00path)
      ![Image](./action.yml)
    MARKDOWN
    write("_layouts/default.html", '<html><body>{{ content }}<a href="./action.yml">Layout</a></body></html>')
    write("action.yml")
    write("docs.md")
    write("scripts/my script+#.sh")
    write("scripts/café+.sh")
    File.write(File.join(@checkout, "LICENSE"), "License\n")
    FileUtils.mkdir_p(File.join(@root, "checkout-extra"))
    File.write(File.join(@root, "checkout-extra/file"), "Outside\n")
    sha = commit

    build

    assert_equal({
      "Action" => raw_url(sha, "site/action.yml"),
      "Script" => raw_url(sha, "site/scripts/my%20script%2B%23.sh?format=raw&download=1#usage"),
      "Unicode" => raw_url(sha, "site/scripts/caf%C3%A9%2B.sh"),
      "License" => raw_url(sha, "LICENSE"),
      "Docs" => "docs.md",
      "Website" => "https://example.com",
      "Section" => "#installation",
      "Missing" => "./missing",
      "Directory" => "./scripts",
      "Outside" => "./../../checkout-extra/file",
      "Invalid" => "./bad%00path",
      "Layout" => "./action.yml"
    }, links)
    assert_equal "./action.yml", html("index.html").at_css("img")["src"]
  end

  def test_resolves_links_from_page_post_and_collection_source_directories
    sources = {
      "nested/page.md" => "nested",
      "content/_posts/2020-01-01-entry.md" => "post",
      "content/_examples/example.md" => "example"
    }
    sources.each do |path, slug|
      write(path, "---\npermalink: /#{slug}/\n---\n[Data](./data.yml)\n")
      write("#{File.dirname(path)}/data.yml")
    end
    sha = commit

    build

    sources.each do |path, slug|
      assert_equal raw_url(sha, "site/#{File.dirname(path)}/data.yml"), links("#{slug}/index.html")["Data"]
    end
  end

  def test_pins_detached_head_and_ignores_staged_and_untracked_files
    write("index.md", "---\n---\n[Old](./old.yml)\n[Staged](./staged.yml)\n[Untracked](./untracked.yml)\n")
    write("old.yml")
    first_sha = commit
    write("staged.yml")
    second_sha = commit
    git("checkout", "--detach", first_sha)
    write("staged.yml")
    git("add", "site/staged.yml")
    write("untracked.yml")
    File.delete(File.join(@source, "old.yml"))

    build

    assert_equal raw_url(first_sha, "site/old.yml"), links["Old"]
    assert_equal "./staged.yml", links["Staged"]
    assert_equal "./untracked.yml", links["Untracked"]

    git("checkout", "--detach", second_sha)
    build

    assert_equal raw_url(second_sha, "site/staged.yml"), links["Staged"]
  end

  def test_repository_environment_overrides_site_configuration
    write("index.md", "---\n---\n[Action](./action.yml)\n")
    write("action.yml")
    sha = commit

    ENV["GITHUB_REPOSITORY"] = "example/actions"
    build
    assert_equal raw_url(sha, "site/action.yml", "example/actions"), links["Action"]

    ENV["RAW_LINK_REPOSITORY"] = "example/fork"
    build
    assert_equal raw_url(sha, "site/action.yml", "example/fork"), links["Action"]
  end

  def test_leaves_links_alone_outside_a_git_checkout
    write("index.md", "---\n---\n[Action](./action.yml)\n")
    write("action.yml")

    build

    assert_equal "./action.yml", links["Action"]
  end

  def test_leaves_links_alone_without_a_github_repository
    write("_config.yml", "plugins: [jekyll-raw-links]\n")
    write("index.md", "---\n---\n[Action](./action.yml)\n")
    write("action.yml")
    commit

    build

    assert_equal "./action.yml", links["Action"]
  end

  private

  def write(path, content = "fixture\n")
    file = File.join(@source, path)
    FileUtils.mkdir_p(File.dirname(file))
    File.write(file, content)
  end

  def git(*args)
    output, error, status = Open3.capture3("git", "-C", @checkout, *args)
    raise "git #{args.join(' ')} failed: #{error}" unless status.success?

    output.strip
  end

  def commit
    git("init", "--quiet") unless File.directory?(File.join(@checkout, ".git"))
    git("add", ".")
    git("-c", "user.name=Test", "-c", "user.email=test@example.com",
        "commit", "--quiet", "--no-gpg-sign", "-m", "Update fixture")
    git("rev-parse", "HEAD")
  end

  def build
    config = Jekyll.configuration("source" => @source, "destination" => @destination, "quiet" => true)
    Jekyll::Site.new(config).process
  end

  def html(path)
    Nokogiri::HTML(File.read(File.join(@destination, path)))
  end

  def links(path = "index.html")
    html(path).css("a").to_h { |link| [link.text, link["href"]] }
  end

  def raw_url(sha, path, repo = "example/project")
    "https://raw.githubusercontent.com/#{repo}/#{sha}/#{path}"
  end
end
