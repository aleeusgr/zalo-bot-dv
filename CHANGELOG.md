# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/).

## [0.2.0] - 2026-08-27

### Added

- `ollama-generate.sh` — reusable Ollama API caller (configurable via `OLLAMA_URL`, `OLLAMA_MODEL`)
- `log-message.sh` — persists every incoming message to `data/messages.jsonl` as JSONL
- `inspect-messages.sh` — CLI to view/filter message history (`--chat-id`, `--since`, `--until`, `--limit`)
- Bats tests for `ollama-generate.sh`, `log-message.sh`, `inspect-messages.sh`

### Changed

- `responder-loop.sh` — extracted Ollama call to `ollama-generate.sh`, added message logging before processing, all external commands now configurable via env vars (`GET_UPDATES`, `SEND_MESSAGE`, `OLLAMA_GENERATE`, `LOG_MESSAGE`)

### Fixed

- `.gitignore` — excludes `data/` directory (runtime logs)
- `responder-loop.sh` — fixed Zalo API field mappings: `chat.id` (not `from.id`) for chat routing, `from.display_name` (not `from.name`) for sender name
- `log-message.sh` — added `chat_type` field (PRIVATE/GROUP) to message records
- `inspect-messages.sh` — added `--chat-type` filter option

## [0.1.0] - 2026-08-23

### Added

- `send-message.sh` for sending messages via Zalo Bot API
- `responder-loop.sh` for polling messages and generating AI replies
- Ollama integration with the `cogito` model
- `get-updates.sh` for polling the Zalo Bot API
