# mac-calendar-cli

A terminal application for managing Apple Calendar on macOS. Features both an interactive TUI (terminal user interface) and a JSON-capable CLI for scripting and AI agent integration.

Built with Swift and EventKit. Companion app to [mac-reminders-cli](https://github.com/trilambda122/mac-reminders-cli).

## Features

- **Interactive TUI** -- two-panel layout with day-grouped events and box-drawing borders
- **Full CLI** -- 12 commands with JSON and table output
- **Full CRUD** -- create, read, update, delete events and calendars
- **All calendar sources** -- iCloud, Exchange, subscribed, and local calendars
- **Day-grouped events** -- events organized by day with time ranges
- **Date range navigation** -- arrow keys or `[`/`]` to shift weeks, `w` to toggle day/week view
- **Search & filter** -- real-time filtering with `/`
- **Sorting** -- by start date, title, or calendar
- **Natural language dates with times** -- `tomorrow at 3pm`, `next monday at 10:00`, `in 3 days`
- **Recurring events** -- daily, weekly, monthly, yearly with span control on delete
- **Export & import** -- backup and restore as JSON
- **Config file** -- persistent preferences at `~/.config/calendar/config.json`
- **Security hardened** -- input sanitization, atomic writes, restricted file permissions, signal handling

## Requirements

- macOS 14 (Sonoma) or later
- Swift 6.0+
- Xcode 16+ (for building)

## Installation

### Build from source

```bash
git clone https://github.com/trilambda122/mac-calendar-cli.git
cd mac-calendar-cli
make install
```

This builds a release binary, ad-hoc signs it, and copies it to `/usr/local/bin/calcli`.

### Manual build

```bash
swift build -c release
codesign --force --sign - .build/release/calcli
cp .build/release/calcli /usr/local/bin/calcli
```

## Permissions

On first run, macOS will prompt you to grant Calendar access. Both your terminal emulator (Terminal.app, iTerm2, etc.) and the `calcli` binary need permission. Manage this in **System Settings > Privacy & Security > Calendars**.

## Usage

### TUI Mode (Interactive)

Launch the interactive terminal UI:

```bash
calcli
```

**TUI Keyboard Shortcuts:**

| Key | Calendars Panel | Events Panel |
|-----|----------------|--------------|
| `j` / `k` | Navigate up/down | Navigate up/down |
| `Tab` | Switch to events | Switch to calendars |
| `Enter` | Select calendar | -- |
| `n` | New calendar | New event |
| `e` | Rename calendar | Edit event |
| `d` | Delete calendar | Delete event |
| `←` / `→` | -- | Shift date range back/forward |
| `w` | -- | Toggle day/week view |
| `/` | -- | Search/filter events |
| `s` | -- | Sort events |
| `q` | Quit | Quit |

### CLI Mode

All commands support `--format json` for machine-readable output. When piped, JSON is the default.

**List all calendars:**

```bash
calcli list
```

**Show events in a calendar:**

```bash
calcli show Work
calcli show Work --from today --to "in 2 weeks"
```

**Today's and tomorrow's events:**

```bash
calcli today
calcli today --calendar Work
calcli tomorrow
```

**Create an event:**

```bash
calcli add Work --title "Team Meeting" --start "tomorrow at 10am" --end "tomorrow at 11am"
calcli add Work --title "Lunch" --start "friday at 12pm" --location "Cafe"
calcli add Family --title "Birthday" --start "next saturday" --all-day
calcli add Work --title "Weekly Sync" --start "monday at 9am" --repeat weekly
```

**Edit an event:**

```bash
calcli edit Work "Team Meeting" --start "tomorrow at 2pm"
calcli edit --event-id <ID> --title "New Title" --location "Room 42"
```

**Delete an event:**

```bash
calcli delete Work "Team Meeting"
calcli delete --event-id <ID> --yes
calcli delete Work "Weekly Sync" --future    # delete this and all future occurrences
```

**Manage calendars:**

```bash
calcli create-calendar --name "Projects"
calcli delete-calendar "Old Calendar"
```

**Export & import:**

```bash
calcli export --file ~/backup.json
calcli export --calendar Work --from today --to "in 30 days" --file ~/work.json
calcli import ~/backup.json --dry-run
calcli import ~/backup.json
```

**Configuration:**

```bash
calcli config show
calcli config set --default-calendar Work
calcli config set --default-view day
calcli config set --default-range-days 14
calcli config reset
```

### JSON Output for AI Agents

All commands output a JSON envelope when piped or when `--format json` is specified:

```json
{
  "ok": true,
  "data": [ ... ],
  "error": null
}
```

Use stable event IDs for reliable scripting:

```bash
calcli show Work --format json | jq '.data[].id'
calcli edit --event-id "ABC123-DEF456" --title "Updated"
```

### Natural Language Dates with Times

The `--start` and `--end` flags accept natural language:

| Input | Resolves to |
|-------|-------------|
| `today` | Today at 9:00 AM |
| `tomorrow` | Tomorrow at 9:00 AM |
| `tomorrow at 3pm` | Tomorrow at 3:00 PM |
| `next monday at 10:00` | Next Monday at 10:00 AM |
| `friday at 2:30pm` | Next Friday at 2:30 PM |
| `in 3 days` | 3 days from now at 9:00 AM |
| `3pm` | Today at 3:00 PM |
| `15:30` | Today at 3:30 PM |
| `2026-04-01 14:30` | Exact date and time |
| `2026-04-01` | That date at 9:00 AM |

## Architecture

The project follows an MVC pattern with two targets:

- **CalendarKit** -- library target with domain models, protocols, date/time parser, and formatters (testable, no EventKit dependency)
- **Calendar** -- executable target with EventKit integration, TUI, CLI commands, and controllers

```
Sources/
  CalendarKit/          # Library (models, formatters, date/time parser)
  Calendar/
    Commands/           # CLI subcommands (Argument Parser)
    Controllers/        # TUI orchestration
    Models/             # EventKit wrapper, app state, config
    Views/
      CLI/              # JSON and table output formatters
      TUI/              # Terminal renderer and components
```

## Running Tests

```bash
swift test
```

35 tests covering date/time parsing, formatters, and models.

## Related

- [mac-reminders-cli](https://github.com/trilambda122/mac-reminders-cli) -- companion app for Apple Reminders

## License

MIT
