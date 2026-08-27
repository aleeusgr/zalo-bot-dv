# Zalo Bot

A Zalo chatbot that auto-replies to messages using a local [Ollama](https://ollama.com/) LLM.

## Prerequisites

- `curl` and `jq`
- A running [Ollama](https://ollama.com/) instance with the `cogito` model
- A [Zalo Bot](https://bot-platform.zalo.me/) token

## Setup

1. Create a `secrets` file with your bot token:

```
BOT_TOKEN=<your-token>
```

2. Ensure Ollama is running locally:

```sh
ollama serve
ollama pull cogito
```

## Usage

Run the responder loop (polls for messages, generates AI replies):

```sh
./responder-loop.sh
```

Or use the scripts individually:

```sh
./get-updates.sh                          # poll for one message
./send-message.sh <chat_id> <text>        # send a message
./ollama-generate.sh "<prompt>"           # query the LLM
./log-message.sh <chat_id> <chat_type> <sender_id> <sender_name> <message_id> <text>
./inspect-messages.sh                       # show all logged messages
./inspect-messages.sh --chat-id <id>        # filter by chat
./inspect-messages.sh --chat-type GROUP     # filter by chat type
./inspect-messages.sh --limit 10            # last 10 messages
```

## How it works

1. `get-updates.sh` long-polls the Zalo Bot API for incoming messages
2. The message is logged to `data/messages.jsonl` via `log-message.sh`
3. The message text is sent to a local Ollama instance (`cogito` model) via `ollama-generate.sh`
4. The AI response is sent back to the user via `send-message.sh`

## Group Chat Behavior

In group chats, the bot **only receives messages when:**
- A user **@mentions** the bot (e.g., `@BotName order 2 pho`)
- A user **replies/quotes** a message the bot previously sent

The bot does not see other group messages. All interactions must be explicitly invoked.

## Configuration

All scripts are configurable via environment variables:

| Variable | Default | Purpose |
|---|---|---|
| `OLLAMA_URL` | `http://127.0.0.1:11434/api/generate` | Ollama API endpoint |
| `OLLAMA_MODEL` | `cogito` | LLM model name |
| `MESSAGES_LOG` | `./data/messages.jsonl` | Message history file |
| `SECRETS_FILE` | `./secrets` | Bot token file |
| `GET_UPDATES` | `./get-updates.sh` | Overridable polling command |
| `SEND_MESSAGE` | `./send-message.sh` | Overridable send command |
| `OLLAMA_GENERATE` | `./ollama-generate.sh` | Overridable Ollama command |
| `LOG_MESSAGE` | `./log-message.sh` | Overridable message logger |

