# Paleoplay GitHub Action

GitHub Action for running the Paleoplay tool for your gamelog.

## Inputs

| Input               | Description                                                                        | Required | Default                  |
| ------------------- | ---------------------------------------------------------------------------------- | -------- | ------------------------ |
| user                | Steam user to pull screenshots from                                                | false    | n/a                      |
| tinify_api_key      | Tinify API key for optimising images (required unless `dry_run` is `"true"`)       | false    | n/a                      |
| steam_api_key       | Steam Web API key for reading screenshots (required when `user` is set)            | false    | n/a                      |
| max_images          | Maximum images to compress in one run, rounded down to whole posts                 | false    | 100                      |
| android_dir         | Local directory containing Android screenshots                                     | false    | n/a                      |
| rclone_source       | Optional rclone remote path (e.g. `gdrive:GamelogScreenshots`) to sync screenshots | false    | n/a                      |
| rclone_gdrive_token | Google Drive rclone OAuth token JSON (used when `rclone_source` is `gdrive:...`)   | false    | n/a                      |
| rclone_config       | Full `rclone.conf` contents for any other rclone backend (R2, Dropbox, etc.)       | false    | n/a                      |
| igdb_client_id      | Twitch/IGDB Client ID for Android game metadata                                    | false    | n/a                      |
| igdb_client_secret  | Twitch/IGDB Client Secret for Android game metadata                                | false    | n/a                      |
| android_overrides   | Optional YAML file mapping Android package names to IGDB titles/IDs or `ignore`    | false    | `android-overrides.yaml` |
| dry_run             | Set to `"true"` to dry-run Android posts without Tinify or writing files           | false    | `"false"`                |
| include_today       | Set to `"true"` to include Android screenshots dated today                         | false    | `"false"`                |

## Outputs

None.

## Steam

The Steam user is the vanity URL from your Steam profile

```
https://steamcommunity.com/id/<user>/
```

Screenshots are read through the Steam Web API, which needs a key. You can get one for free on the [Steam API key page](https://steamcommunity.com/dev/apikey).

Posts are only written once a day is complete, so screenshots taken today are published on the next run after midnight UTC.

## Tinify

Tinify is used to optimse images for size and content. A free account should be fine, but more prolific screenshotters may need to pay. 

You can sign up for a Tinify account on the [TinyPNG Developers page](https://tinypng.com/developers) and check your API consumption on your [Tinify Dashboard](https://tinify.com/dashboard/api).

## Android (Google Drive + IGDB)

Android screenshots synced to a dedicated cloud folder can be pulled automatically via `rclone`, resolved via Google Play and IGDB, and published alongside Steam posts.

1. Sync a dedicated folder on your phone (e.g. `GamelogScreenshots`) to Google Drive using **FolderSync** or **Autosync for Google Drive**.
2. Generate a Google Drive token locally with `rclone authorize "drive"` and store the JSON output as a repository secret (`RCLONE_GDRIVE_TOKEN`).
3. Create a confidential application in the [Twitch Developer Console](https://dev.twitch.tv/console) and store the Client ID and Client Secret as `IGDB_CLIENT_ID` and `IGDB_CLIENT_SECRET`.

## Examples

### Action (Steam + Android)

```yaml
- name: 🎮 Run Paleoplay
  uses: development-and-dinosaurs/paleoplay-github-action@v2
  with:
    user: <user>
    tinify_api_key: ${{ secrets.TINIFY_API_KEY }}
    steam_api_key: ${{ secrets.STEAM_API_KEY }}
    rclone_source: gdrive:GamelogScreenshots
    rclone_gdrive_token: ${{ secrets.RCLONE_GDRIVE_TOKEN }}
    igdb_client_id: ${{ secrets.IGDB_CLIENT_ID }}
    igdb_client_secret: ${{ secrets.IGDB_CLIENT_SECRET }}
```

### Full Workflow

```yaml
name: 🎮📷 Post Screenshots

on:
  schedule:
    - cron: "55 23 * * *"
  workflow_dispatch:

permissions:
  contents: write

jobs:
  deploy:
    name: 🚀 Deploy Application
    runs-on: ubuntu-latest
    steps:
      - name: 🛒 Checkout code
        uses: actions/checkout@v4
        with:
          token: ${{ secrets.PAT }}
      - name: 🎮📷 Run Paleoplay
        uses: development-and-dinosaurs/paleoplay-github-action@v2
        with:
          user: <user>
          tinify_api_key: ${{ secrets.TINIFY_API_KEY }}
          steam_api_key: ${{ secrets.STEAM_API_KEY }}
      - name: ⬆️ Push changes
        uses: stefanzweifel/git-auto-commit-action@v5
        with:
          commit_message: Add posts for today  
```
