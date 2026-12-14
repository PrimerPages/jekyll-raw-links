# jekyll-raw-links

Use ordinary Markdown links to point readers to raw GitHub files at the commit Jekyll is building.

| Markdown link | Result |
| --- | --- |
| `[Action](./action.yml)` | Raw `action.yml` at the checked-out commit |
| `[Script](./scripts/setup.sh)` | Raw `scripts/setup.sh` at the checked-out commit |
| `[License](./LICENSE)` | Raw `LICENSE` at the checked-out commit |
| `[Docs](docs.md)` | Normal Jekyll behavior |
| `[Website](https://example.com)` | Unchanged |
| `[Section](#installation)` | Unchanged |

Paths are relative to the source Markdown file, including for posts and collections. The plugin preserves query strings and fragments and leaves a link alone if its target is outside the repository or is missing from the checked-out commit.

## Installation

Use Jekyll 4.2 or later and build from a Git checkout. While developing the plugin locally, add this to your site's `Gemfile` and adjust the path to the clone.

```ruby
gem "jekyll-raw-links", path: "../jekyll-raw-links"
```

Add the plugin to `_config.yml`. Set `repository` to the GitHub repository that contains the files.

```yaml
plugins:
  - jekyll-raw-links
repository: owner/repo
```

Run `bundle install` and `bundle exec jekyll build`. The plugin reads the first configured repository from `RAW_LINK_REPOSITORY`, `GITHUB_REPOSITORY`, and `repository`, in that order.

If your site loads `jekyll-relative-links`, disable its generator so it leaves `./` links available for conversion.

```yaml
relative_links:
  enabled: false
```

## GitHub Pages and pull requests

Build with a custom GitHub Actions workflow for GitHub Pages so Jekyll can load the plugin. [GitHub Pages plugin support](https://docs.github.com/en/pages/setting-up-a-github-pages-site-with-jekyll/about-github-pages-and-jekyll#plugins)

The URL uses the Git checkout's `HEAD` even in detached HEAD builds. On `pull_request`, GitHub Actions checks out a synthetic merge commit by default. To link to the submitted files at the PR head, check out `github.event.pull_request.head.sha` and set `RAW_LINK_REPOSITORY` to `github.event.pull_request.head.repo.full_name`. [GitHub Actions pull request events](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#pull_request)

## Testing

Run `bundle install` and `bundle exec rake test` from this repository. The tests build temporary Jekyll sites with local Git fixtures and check the generated links. GitHub Actions runs the suite on Ruby 2.7 with Jekyll 4.2 and on Ruby 3.4 with the latest compatible Jekyll.
