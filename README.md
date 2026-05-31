# TidyFlow

A calm, native macOS organizer for cleaning folders safely, with optional advanced automation and privacy-first AI Assist.

TidyFlow helps turn messy folders into something understandable before anything moves. It starts with a simple cleanup flow for Downloads, Desktop, and custom folders, then offers deeper automation only when it is useful.

## What TidyFlow does

TidyFlow scans a folder, previews where files would go, and lets you organize with confidence. The default workflow is intentionally simple:

1. Choose a folder.
2. Review the proposed organization.
3. Select all, some, or one file to include.
4. Confirm the cleanup.
5. Undo if anything needs to go back.

The goal is to reduce file clutter without surprising the user.

## Classic mode

Classic mode is the non-AI version of TidyFlow. It uses clear, deterministic rules such as file type, extension, date, size, Finder tags, and custom categories.

Planned Classic features include:

- Safe scan-before-sort previews
- Select-all, select-none, invert, and individual file selection before organizing
- Single-item and bulk moves into any chosen folder
- Bulk file and folder renaming with prefixes, suffixes, project names, dates, find/replace, case conversion, and numbering
- Bulk Finder tag adding and removal
- Custom folders and categories
- Conflict handling for duplicate names
- Undo history for completed cleanups
- Presets for common folders like Downloads and Desktop
- Finder Quick Action support

## Advanced automation

Advanced automation is available when users want more control, but it stays out of the way by default.

Planned automation features include:

- Watched folders
- Scheduled cleanup runs
- Reusable sorting presets
- Rule priorities and exclusions
- Dry-run previews before automated moves
- Activity logs showing what moved, when, and why

## Privacy-first AI Assist

AI Assist is optional. TidyFlow should remain useful without AI.

The first AI version is planned as a privacy-first suggestion layer. It should use local signals such as filenames, metadata, dates, folder context, and Finder tags before considering anything more sensitive.

AI Assist can use a local LLM endpoint or another API model provider. Document review is approval-based: the app can review candidate documents, compare them against existing project folders, show a suggested destination with a confidence percentage, and move the document only after the user approves.

AI Assist should:

- Suggest categories and rules instead of silently moving files
- Suggest existing project folders for documents with confidence percentages
- Explain why a suggestion was made
- Support local LLMs and configurable API-backed model providers
- Ask for approval before creating or applying AI-generated rules
- Keep file contents on the Mac by default
- Be easy to disable

## Roadmap

- Build a native SwiftUI macOS app
- Separate the sorting engine from the user interface
- Add safe previews, undo, and conflict handling
- Add selection-first organizing and bulk rename, move, and tag operations
- Add custom categories and presets
- Add Finder integration
- Add watched folders and scheduled automations
- Add privacy-first AI Assist with local/API model provider settings
- Explore future iOS and iPadOS support after the macOS app is stable

## Development

TidyFlow is currently a Swift Package macOS app.

Run the core behavior checks:

```bash
./script/build_and_run.sh --checks
```

Build and open the app:

```bash
./script/build_and_run.sh
```
